<#
.SYNOPSIS
    2-stage LLVM Profile-Guided Optimization (PGO) build pipeline for PERSIA DZ (AMD Zen 3).

.DESCRIPTION
    Stage 1 (-Stage instrument):
      Verifies `llvm-profdata` availability, builds an instrumented Zen 3 Release binary
      with `-C profile-generate`, backs up any existing `persia.exe` in `-DeployDir`,
      and deploys the instrumented binary so you can record a 2-minute live driving session.

    Stage 2 (-Stage optimize):
      Merges all `.profraw` files in `-PgoDir` into `persia.profdata`, builds the final
      PGO-optimized Zen 3 Release binary with `-C profile-use`, verifies SHA-256, and
      deploys `persia.exe` to `-DeployDir`.

.EXAMPLE
    .\scripts\build-pgo.ps1 -Stage instrument
    # Run persia.exe and drive in-world for ~2 minutes, then exit cleanly.
    .\scripts\build-pgo.ps1 -Stage optimize
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("instrument", "optimize")]
    [string]$Stage,

    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$DeployDir = "C:\Users\PERSIA\Downloads\vodka-win64",
    [string]$PgoDir = "$env:TEMP\persia-pgo-data",
    [string]$DxcPath = "C:\Users\PERSIA\Tools\DXC\v1.10.2611\bin\x64\dxc.exe"
)

$ErrorActionPreference = "Stop"

function Find-LlvmProfdata {
    $sysroot = (& rustc --print sysroot).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $sysroot) {
        throw "Failed to query rustc sysroot."
    }
    $found = Get-ChildItem -Path $sysroot -Recurse -Filter "llvm-profdata.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) {
        return $found.FullName
    }
    $inPath = Get-Command "llvm-profdata" -ErrorAction SilentlyContinue
    if ($inPath) {
        return $inPath.Source
    }
    return $null
}

$llvmProfdata = Find-LlvmProfdata
if (-not $llvmProfdata) {
    Write-Warning "llvm-profdata.exe was not found in the active Rust sysroot or PATH."
    Write-Host "Install it with: rustup component add llvm-tools" -ForegroundColor Yellow
    exit 1
}

if (-not (Test-Path -LiteralPath $DxcPath)) {
    throw "DXC not found at $DxcPath"
}
$env:DXC = $DxcPath

New-Item -ItemType Directory -Force -Path $PgoDir | Out-Null
New-Item -ItemType Directory -Force -Path $DeployDir | Out-Null

Push-Location $RepoRoot
try {
    $builtExe = Join-Path $RepoRoot "target\release\larp.exe"
    if (-not (Test-Path -LiteralPath $builtExe)) {
        $altExe = Join-Path $RepoRoot "target\release\vodka.exe"
        if (Test-Path -LiteralPath $altExe) { $builtExe = $altExe }
    }

    if ($Stage -eq "instrument") {
        Write-Host "[PGO Stage 1/2] Cleaning old .profraw files in $PgoDir..." -ForegroundColor Cyan
        Get-ChildItem -Path $PgoDir -Filter "*.profraw" -ErrorAction SilentlyContinue | Remove-Item -Force

        $env:RUSTFLAGS = "-C target-cpu=znver3 -C profile-generate=$PgoDir"
        Write-Host "[PGO Stage 1/2] Building instrumented Zen 3 Release..." -ForegroundColor Cyan
        & cargo build --release --locked -p larp
        if ($LASTEXITCODE -ne 0) {
            throw "cargo build (instrument) failed with exit code $LASTEXITCODE"
        }

        if (-not (Test-Path -LiteralPath $builtExe)) {
            $builtExe = Join-Path $RepoRoot "target\release\vodka.exe"
        }
        $destExe = Join-Path $DeployDir "persia.exe"
        $backupExe = Join-Path $DeployDir "persia.exe.pre-pgo.bak"
        if ((Test-Path -LiteralPath $destExe) -and -not (Test-Path -LiteralPath $backupExe)) {
            Copy-Item -LiteralPath $destExe -Destination $backupExe -Force
            Write-Host "[PGO Stage 1/2] Backed up existing persia.exe to $backupExe" -ForegroundColor DarkGray
        }
        Copy-Item -LiteralPath $builtExe -Destination $destExe -Force
        Write-Host "[PGO Stage 1/2] Instrumented persia.exe deployed to $destExe" -ForegroundColor Green
        Write-Host "Next: Launch persia.exe, drive in-world for ~2 minutes, exit cleanly, then run:" -ForegroundColor Yellow
        Write-Host "  .\scripts\build-pgo.ps1 -Stage optimize" -ForegroundColor White
    }
    elseif ($Stage -eq "optimize") {
        $rawFiles = Get-ChildItem -Path $PgoDir -Filter "*.profraw" -ErrorAction SilentlyContinue
        if (-not $rawFiles -or $rawFiles.Count -eq 0) {
            throw "No .profraw files found in $PgoDir. Run -Stage instrument and play a 2-minute session first."
        }
        $profData = Join-Path $PgoDir "persia.profdata"
        Write-Host "[PGO Stage 2/2] Merging $($rawFiles.Count) .profraw file(s) with $llvmProfdata..." -ForegroundColor Cyan
        & $llvmProfdata merge -o $profData @($rawFiles.FullName)
        if ($LASTEXITCODE -ne 0) {
            throw "llvm-profdata merge failed with exit code $LASTEXITCODE"
        }

        $env:RUSTFLAGS = "-C target-cpu=znver3 -C profile-use=$profData -C llvm-args=-pgo-warn-missing-function=false"
        Write-Host "[PGO Stage 2/2] Building PGO-optimized Zen 3 Release..." -ForegroundColor Cyan
        & cargo build --release --locked -p larp
        if ($LASTEXITCODE -ne 0) {
            throw "cargo build (optimize) failed with exit code $LASTEXITCODE"
        }

        if (-not (Test-Path -LiteralPath $builtExe)) {
            $builtExe = Join-Path $RepoRoot "target\release\vodka.exe"
        }
        $destExe = Join-Path $DeployDir "persia.exe"
        Copy-Item -LiteralPath $builtExe -Destination $destExe -Force
        $srcHash = (Get-FileHash -LiteralPath $builtExe -Algorithm SHA256).Hash
        $dstHash = (Get-FileHash -LiteralPath $destExe -Algorithm SHA256).Hash
        if ($srcHash -ne $dstHash) {
            throw "SHA-256 verification failed after deploy ($srcHash != $dstHash)"
        }
        Write-Host "[PGO Stage 2/2] Deployed PGO-optimized persia.exe (SHA256: $dstHash)" -ForegroundColor Green
    }
}
finally {
    Pop-Location
}
