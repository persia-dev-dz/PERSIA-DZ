@echo off
setlocal EnableExtensions DisableDelayedExpansion
title PERSIA DZ v1.0 - Fork of VODKA for Low-End PCs
chcp 65001 >nul 2>&1

set "ROOT=%~dp0"
set "CFG_FILE=%ROOT%persia_config.cmd"
set "PERSIA_EXE=%ROOT%persia.exe"

if not exist "%PERSIA_EXE%" (
    echo [ERROR] persia.exe not found next to PERSIA-DZ.cmd:
    echo   "%PERSIA_EXE%"
    echo.
    pause
    exit /b 1
)

call :load_defaults
if exist "%CFG_FILE%" call "%CFG_FILE%"

if not defined GTA_DIR call :wizard_paths
if not exist "%SCARLETT_EXE%" call :wizard_paths

:main_menu
cls
call :probe_status
echo ============================================================================
echo   PERSIA DZ v1.0   ^(Fork of VODKA for Low-End PCs - GPL-3.0^)
echo ============================================================================
echo   GTA Folder   : %GTA_DIR%
echo   Title EXE    : %SCARLETT_EXE%
echo ----------------------------------------------------------------------------
echo   Profile      : %HW_PROFILE%      DLSS Preset : %DLSS_PRESET%      VRS : %VRS_LABEL%
echo   FG / MFG     : %FG_MODE%          MFG Unlocker: %MFG_UNLOCKER%    Async: %ASYNC_LABEL%    Overlay: %OVERLAY_MODE%
echo ----------------------------------------------------------------------------
echo   Runtimes     : DLSS %DLSS_STAT% ^| Streamline %SL_STAT% ^| MFG %MFG_STAT% ^| HAGS %HAGS_STAT%
echo ============================================================================
echo.
echo   [1] Launch Game - Xbox Series S Mode   ^(Recommended for 6GB / Low-End PCs^)
echo   [2] Launch Game - Xbox Series X Mode   ^(Higher fidelity / 8GB+ GPUs^)
echo   [3] Configure GTA Folder ^& game_scarlett_master.exe Path
echo   [4] Apply Preset ^(PERSIA RTX 3050 6GB [MFG x3] or Native [No FG]^)
echo   [5] Open settings.ini in Notepad       ^(Customize everything freely^)
echo   [6] Customize Runtime Options          ^(FG/MFG, Unlocker, Profile, VRS, Overlay^)
echo   [7] MFG Unlocker, Streamline ^& DLSS Setup / Health Check
echo   [8] Clear Shader Cache                 ^(Keeps saves ^& settings.ini safe^)
echo   [0] Exit
echo.
set "PICK="
set /p "PICK=Choose an option [0-8]: "
if "%PICK%"=="1" goto launch_series_s
if "%PICK%"=="2" goto launch_series_x
if "%PICK%"=="3" (
    call :wizard_paths
    goto main_menu
)
if "%PICK%"=="4" goto menu_presets
if "%PICK%"=="5" goto open_settings
if "%PICK%"=="6" goto menu_options
if "%PICK%"=="7" goto menu_health
if "%PICK%"=="8" goto clear_cache
if "%PICK%"=="0" exit /b 0
goto main_menu

:launch_series_s
set "CONSOLE_MODE=series-s"
goto do_launch

:launch_series_x
set "CONSOLE_MODE=series-x"
goto do_launch

:do_launch
call :probe_status
if not "%FG_MODE%"=="off" (
    if "%SL_STAT%"=="[MISSING]" goto warn_missing_fg
    if "%MFG_UNLOCKER%"=="on" if "%MFG_STAT%"=="[MISSING]" if not "%FG_MODE%"=="2x" goto warn_missing_fg
)
goto run_game_now

:warn_missing_fg
cls
echo [WARNING] Frame Generation ^(%FG_MODE%^) requires NVIDIA Streamline DLLs in:
echo   "%ROOT%streamline\"
echo and ^(for RTX 20/30 MFG x3/x4^) MFGUnlocker.dll in:
echo   "%ROOT%mfg\"
echo.
echo Current status: DLSS %DLSS_STAT% ^| Streamline %SL_STAT% ^| MFG %MFG_STAT%
echo.
echo   [N] Launch Native instead ^(FG=off temporarily for this launch^)
echo   [G] Open MFG_STREAMLINE_SETUP.md Guide
echo   [C] Continue launching with %FG_MODE% anyway
echo   [B] Back to Main Menu
echo.
set "FGPICK="
set /p "FGPICK=Select [N/G/C/B]: "
if /i "%FGPICK%"=="N" (
    set "TEMP_FG_OFF=1"
    goto run_game_now
)
if /i "%FGPICK%"=="G" (
    if exist "%ROOT%MFG_STREAMLINE_SETUP.md" start "" notepad "%ROOT%MFG_STREAMLINE_SETUP.md"
    goto main_menu
)
if /i "%FGPICK%"=="C" goto run_game_now
goto main_menu

:run_game_now
cls
if not exist "%SCARLETT_EXE%" (
    echo [ERROR] Executable not found:
    echo   "%SCARLETT_EXE%"
    pause
    goto main_menu
)
setlocal DisableDelayedExpansion
set "LARP_GAME_DIR=%GTA_DIR%"
set "LARP_HARDWARE_PROFILE=%HW_PROFILE%"
set "LARP_PERSIA_VRS=%VRS_MODE%"
set "LARP_ASYNC_COMPUTE=%ASYNC_COMPUTE%"

if "%DLSS_PRESET%"=="k" (
    set "LARP_DLSS_PRESET=K"
) else (
    set "LARP_DLSS_PRESET="
)

if "%OVERLAY_MODE%"=="compact" (
    set "LARP_PERF_OVERLAY=simple"
) else (
    set "LARP_PERF_OVERLAY=%OVERLAY_MODE%"
)

if exist "%ROOT%dlss\nvngx_dlss.dll" (
    set "LARP_DLSS_PATH=%ROOT%dlss"
)
if exist "%ROOT%streamline\sl.interposer.dll" (
    set "LARP_STREAMLINE_DIR=%ROOT%streamline"
)
if exist "%ROOT%fsr\amd_fidelityfx_loader_dx12.dll" (
    set "LARP_FSR_PATH=%ROOT%fsr"
)

set "EFFECTIVE_FG=%FG_MODE%"
if "%TEMP_FG_OFF%"=="1" set "EFFECTIVE_FG=off"

if "%EFFECTIVE_FG%"=="off" (
    set "LARP_FRAME_GENERATION=off"
    set "LARP_MFG_UNLOCKER="
) else (
    set "LARP_FRAME_GENERATION=%EFFECTIVE_FG%"
    set "LARP_FRAME_GENERATOR=dlss"
    if "%MFG_UNLOCKER%"=="on" if exist "%ROOT%mfg\MFGUnlocker.dll" (
        set "LARP_MFG_UNLOCKER=%ROOT%mfg\MFGUnlocker.dll"
    ) else (
        set "LARP_MFG_UNLOCKER="
    )
)

echo Launching PERSIA DZ v1.0 ^(%CONSOLE_MODE%^)...
echo   EXE     : "%SCARLETT_EXE%"
echo   Profile : %LARP_HARDWARE_PROFILE% ^| FG=%EFFECTIVE_FG% ^| DLSS=%DLSS_PRESET% ^| VRS=%LARP_PERSIA_VRS%
echo.
pushd "%ROOT%" >nul 2>&1
"%PERSIA_EXE%" run "%SCARLETT_EXE%" --execute --console %CONSOLE_MODE%
set "EXIT_CODE=%ERRORLEVEL%"
popd >nul 2>&1
endlocal & set "LAST_EXIT=%EXIT_CODE%"
set "TEMP_FG_OFF="
if not "%LAST_EXIT%"=="0" (
    echo.
    echo [ERROR] persia.exe exited with code %LAST_EXIT%.
    pause
)
goto main_menu

:wizard_paths
cls
echo ============================================================================
echo   PERSIA DZ v1.0 - Path Setup Wizard
echo ============================================================================
echo Paste or drag-and-drop your GTA root folder ^(e.g. C:\GTA^).
echo.
:ask_gta_dir
set "IN_GTA="
set /p "IN_GTA=GTA Folder [%GTA_DIR%]: "
if not defined IN_GTA set "IN_GTA=%GTA_DIR%"
if not defined IN_GTA goto ask_gta_dir
set "IN_GTA=%IN_GTA:"=%"
if "%IN_GTA:~-1%"=="\" set "IN_GTA=%IN_GTA:~0,-1%"
if not exist "%IN_GTA%" (
    echo [ERROR] Folder does not exist: "%IN_GTA%"
    goto ask_gta_dir
)
set "GTA_DIR=%IN_GTA%"
set "AUTO_EXE=%GTA_DIR%\game_scarlett_master.exe"
if exist "%AUTO_EXE%" (
    echo [OK] Found "%AUTO_EXE%"
    set "SCARLETT_EXE=%AUTO_EXE%"
    goto confirm_save_paths
)
:ask_scarlett_exe
echo [WARN] game_scarlett_master.exe not found inside "%GTA_DIR%".
echo Paste or drag-and-drop full path to game_scarlett_master.exe:
set "IN_EXE="
set /p "IN_EXE=Title EXE [%SCARLETT_EXE%]: "
if not defined IN_EXE set "IN_EXE=%SCARLETT_EXE%"
if not defined IN_EXE goto ask_scarlett_exe
set "IN_EXE=%IN_EXE:"=%"
if not exist "%IN_EXE%" (
    echo [ERROR] File does not exist: "%IN_EXE%"
    goto ask_scarlett_exe
)
set "SCARLETT_EXE=%IN_EXE%"

:confirm_save_paths
call :save_config
echo.
echo Saved configuration to persia_config.cmd.
timeout /t 2 >nul 2>&1
exit /b 0

:menu_presets
cls
call :find_settings_ini
echo ============================================================================
echo   Apply PERSIA Preset ^(Non-Destructive: Backs up settings.ini -> .bak^)
echo ============================================================================
echo   Target settings file: "%SETTINGS_INI%"
echo.
echo   [1] PERSIA RTX 3050 6GB ^(MFG x3^) - Performance DLSS, Preset K, VRS OFF, MFG 3x
echo   [2] PERSIA RTX 3050 6GB ^(Native / No FG^) - Same low-VRAM profile, FG OFF
echo   [0] Back
echo.
set "PRESET_PICK="
set /p "PRESET_PICK=Select preset [0-2]: "
if "%PRESET_PICK%"=="0" goto main_menu
set "SRC_PRESET="
if "%PRESET_PICK%"=="1" set "SRC_PRESET=%ROOT%presets\persia_rtx3050_6gb_mfg3x.ini"
if "%PRESET_PICK%"=="2" set "SRC_PRESET=%ROOT%presets\persia_rtx3050_6gb_native.ini"
if not defined SRC_PRESET goto menu_presets
if not exist "%SRC_PRESET%" (
    echo [ERROR] Preset file missing: "%SRC_PRESET%"
    pause
    goto menu_presets
)
for %%I in ("%SETTINGS_INI%") do set "SETTINGS_DIR=%%~dpI"
if not exist "%SETTINGS_DIR%" mkdir "%SETTINGS_DIR%" >nul 2>&1
if exist "%SETTINGS_INI%" (
    copy /y "%SETTINGS_INI%" "%SETTINGS_INI%.bak" >nul 2>&1
    echo [OK] Backed up previous settings to "%SETTINGS_INI%.bak"
)
copy /y "%SRC_PRESET%" "%SETTINGS_INI%" >nul 2>&1
if "%ERRORLEVEL%"=="0" (
    echo [OK] Applied preset to "%SETTINGS_INI%"
    if "%PRESET_PICK%"=="1" set "FG_MODE=3x" & set "MFG_UNLOCKER=on"
    if "%PRESET_PICK%"=="2" set "FG_MODE=off"
    call :save_config
) else (
    echo [ERROR] Failed to write "%SETTINGS_INI%"
)
pause
goto main_menu

:open_settings
call :find_settings_ini
if not exist "%SETTINGS_INI%" (
    echo [INFO] settings.ini does not exist yet at "%SETTINGS_INI%".
    echo Run the game once or apply a preset via [4] first.
    pause
    goto main_menu
)
start "" notepad "%SETTINGS_INI%"
goto main_menu

:menu_options
cls
call :probe_status
echo ============================================================================
echo   Customize Runtime Options ^(Saved to persia_config.cmd^)
echo ============================================================================
echo   [1] Cycle Frame Generation / MFG : %FG_MODE%   ^(off -^> 2x -^> 3x -^> 4x^)
echo   [2] Toggle MFG Unlocker          : %MFG_UNLOCKER%
echo   [3] Toggle Hardware Profile      : %HW_PROFILE% ^(auto / persia^)
echo   [4] Toggle DLSS Preset           : %DLSS_PRESET% ^(k / default^)
echo   [5] Toggle VRS                   : %VRS_LABEL%   ^(default OFF for sharp geo^)
echo   [6] Toggle Async Compute         : %ASYNC_LABEL%
echo   [7] Cycle F9 Overlay             : %OVERLAY_MODE% ^(full / compact / off^)
echo   [0] Back to Main Menu
echo.
set "OPTPICK="
set /p "OPTPICK=Toggle [0-7]: "
if "%OPTPICK%"=="1" call :cycle_fg
if "%OPTPICK%"=="2" call :toggle_var MFG_UNLOCKER on off
if "%OPTPICK%"=="3" call :toggle_var HW_PROFILE auto persia
if "%OPTPICK%"=="4" call :toggle_var DLSS_PRESET k default
if "%OPTPICK%"=="5" call :toggle_var VRS_MODE 0 1
if "%OPTPICK%"=="6" call :toggle_var ASYNC_COMPUTE 1 0
if "%OPTPICK%"=="7" call :cycle_overlay
if "%OPTPICK%"=="0" (
    call :save_config
    goto main_menu
)
call :save_config
goto menu_options

:menu_health
cls
call :probe_status
echo ============================================================================
echo   MFG Unlocker, Streamline ^& DLSS Health Check
echo ============================================================================
echo   Windows HAGS ^(HwSchMode=2^)    : %HAGS_STAT%
echo     Path: Settings -^> System -^> Display -^> Graphics -^> Default graphics settings
echo.
echo   Folder: %ROOT%
echo   - dlss\nvngx_dlss.dll          : %DLSS_STAT%
echo   - streamline\sl.interposer.dll : %SL_STAT%
echo   - streamline\sl.dlss_g.dll     : %SL_DLSSG_STAT%
echo   - mfg\MFGUnlocker.dll          : %MFG_STAT%
echo   - fsr\amd_fidelityfx_loader_dx12.dll : %FSR_STAT%
echo   - D3D12\D3D12Core.dll          : %D3D12_STAT%
echo ============================================================================
echo   [A] Create empty dlss\ streamline\ mfg\ fsr\ folders now
echo   [B] Open MFG_STREAMLINE_SETUP.md in Notepad
echo   [C] Open NVIDIA Streamline Releases in Browser
echo   [D] Open MFG-Unlocker v1.7.3 Releases in Browser
echo   [0] Back to Main Menu
echo.
set "HPICK="
set /p "HPICK=Choose [A/B/C/D/0]: "
if /i "%HPICK%"=="A" (
    for %%D in (dlss streamline mfg fsr) do (
        if not exist "%ROOT%%%D" mkdir "%ROOT%%%D" >nul 2>&1
    )
    echo [OK] Created folders next to persia.exe.
    pause
    goto menu_health
)
if /i "%HPICK%"=="B" (
    if exist "%ROOT%MFG_STREAMLINE_SETUP.md" (
        start "" notepad "%ROOT%MFG_STREAMLINE_SETUP.md"
    ) else (
        echo [WARN] MFG_STREAMLINE_SETUP.md not found next to PERSIA-DZ.cmd.
        pause
    )
    goto menu_health
)
if /i "%HPICK%"=="C" (
    start "" "https://github.com/NVIDIA-RTX/Streamline/releases"
    goto menu_health
)
if /i "%HPICK%"=="D" (
    start "" "https://github.com/dashdogy/MFG-Unlocker/releases"
    goto menu_health
)
if "%HPICK%"=="0" goto main_menu
goto menu_health

:clear_cache
cls
echo ============================================================================
echo   Clear Shader ^& Translation Cache
echo ============================================================================
echo This clears "%LOCALAPPDATA%\larp\cache" ^(and portable "%ROOT%cache" if used^).
echo Your savegames and settings.ini in "%LOCALAPPDATA%\larp\data" are NEVER touched.
echo.
set "YN="
set /p "YN=Are you sure? [Y/N]: "
if /i not "%YN%"=="Y" goto main_menu
if exist "%LOCALAPPDATA%\larp\cache" (
    rmdir /s /q "%LOCALAPPDATA%\larp\cache" >nul 2>&1
    mkdir "%LOCALAPPDATA%\larp\cache" >nul 2>&1
    echo [OK] Cleared "%LOCALAPPDATA%\larp\cache"
)
if exist "%ROOT%cache" (
    rmdir /s /q "%ROOT%cache" >nul 2>&1
    mkdir "%ROOT%cache" >nul 2>&1
    echo [OK] Cleared portable "%ROOT%cache"
)
pause
goto main_menu

:load_defaults
set "GTA_DIR="
set "SCARLETT_EXE="
set "HW_PROFILE=auto"
set "FG_MODE=3x"
set "MFG_UNLOCKER=on"
set "DLSS_PRESET=k"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"
set "OVERLAY_MODE=full"
exit /b 0

:save_config
(
    echo @echo off
    echo set "GTA_DIR=%GTA_DIR%"
    echo set "SCARLETT_EXE=%SCARLETT_EXE%"
    echo set "HW_PROFILE=%HW_PROFILE%"
    echo set "FG_MODE=%FG_MODE%"
    echo set "MFG_UNLOCKER=%MFG_UNLOCKER%"
    echo set "DLSS_PRESET=%DLSS_PRESET%"
    echo set "VRS_MODE=%VRS_MODE%"
    echo set "ASYNC_COMPUTE=%ASYNC_COMPUTE%"
    echo set "OVERLAY_MODE=%OVERLAY_MODE%"
) > "%CFG_FILE%"
exit /b 0

:find_settings_ini
set "SETTINGS_INI="
if exist "%ROOT%data\settings.ini" (
    set "SETTINGS_INI=%ROOT%data\settings.ini"
    exit /b 0
)
for /d %%D in ("%ROOT%data\*") do (
    if exist "%%~fD\settings.ini" (
        set "SETTINGS_INI=%%~fD\settings.ini"
        exit /b 0
    )
)
for /d %%D in ("%LOCALAPPDATA%\larp\data\*") do (
    if exist "%%~fD\settings.ini" (
        set "SETTINGS_INI=%%~fD\settings.ini"
        exit /b 0
    )
)
set "SETTINGS_INI=%LOCALAPPDATA%\larp\data\7952987A\settings.ini"
exit /b 0

:probe_status
if "%VRS_MODE%"=="1" (set "VRS_LABEL=ON") else (set "VRS_LABEL=OFF")
if "%ASYNC_COMPUTE%"=="1" (set "ASYNC_LABEL=ON") else (set "ASYNC_LABEL=OFF")
if exist "%ROOT%dlss\nvngx_dlss.dll" (set "DLSS_STAT=[OK]") else (set "DLSS_STAT=[MISSING]")
if exist "%ROOT%streamline\sl.interposer.dll" (set "SL_STAT=[OK]") else (set "SL_STAT=[MISSING]")
if exist "%ROOT%streamline\sl.dlss_g.dll" (set "SL_DLSSG_STAT=[OK]") else (set "SL_DLSSG_STAT=[MISSING]")
if exist "%ROOT%mfg\MFGUnlocker.dll" (set "MFG_STAT=[OK]") else (set "MFG_STAT=[MISSING]")
if exist "%ROOT%fsr\amd_fidelityfx_loader_dx12.dll" (set "FSR_STAT=[OK]") else (set "FSR_STAT=[MISSING]")
if exist "%ROOT%D3D12\D3D12Core.dll" (set "D3D12_STAT=[OK]") else (set "D3D12_STAT=[MISSING]")
set "HAGS_STAT=[WARN] Disabled (enable in Display Settings)"
for /f "tokens=3" %%A in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" /v HwSchMode ^<nul 2^>nul') do (
    if /i "%%A"=="0x2" set "HAGS_STAT=[OK] Enabled"
    if "%%A"=="2" set "HAGS_STAT=[OK] Enabled"
)
exit /b 0

:toggle_var
call set "CUR_VAL=%%%~1%%"
if /i "%CUR_VAL%"=="%~2" (
    set "%~1=%~3"
) else (
    set "%~1=%~2"
)
exit /b 0

:cycle_fg
if /i "%FG_MODE%"=="off" (set "FG_MODE=2x" & exit /b 0)
if /i "%FG_MODE%"=="2x" (set "FG_MODE=3x" & exit /b 0)
if /i "%FG_MODE%"=="3x" (set "FG_MODE=4x" & exit /b 0)
set "FG_MODE=off"
exit /b 0

:cycle_overlay
if /i "%OVERLAY_MODE%"=="full" (set "OVERLAY_MODE=compact" & exit /b 0)
if /i "%OVERLAY_MODE%"=="compact" (set "OVERLAY_MODE=off" & exit /b 0)
set "OVERLAY_MODE=full"
exit /b 0
