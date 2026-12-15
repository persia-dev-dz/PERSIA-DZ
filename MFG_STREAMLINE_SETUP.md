# PERSIA DZ v1.0 — Streamline, DLSS & MFG Unlocker Setup Guide (MFG x3)

**PERSIA DZ** contains **no proprietary NVIDIA/AMD/Microsoft DLLs** or game files. Follow this one-time setup next to `persia.exe` to unlock **DLSS Super Resolution (Preset K)** and **2x / 3x / 4x Multi Frame Generation (MFG x3)** — including on **RTX 20 / RTX 30 (such as RTX 3050 6GB)** GPUs via MFG-Unlocker.

---

## 1. Mandatory System Prerequisites (RTX 20 / 30 / 40 / 50)

1. **NVIDIA Driver:** Update to the latest NVIDIA GeForce Game Ready Driver (verified on `591.44+` / `621.47+`).
2. **Enable Windows Hardware-Accelerated GPU Scheduling (HAGS) — REQUIRED:**
   - Open **Windows Settings** → **System** → **Display** → **Graphics** → **Change default graphics settings**.
   - Turn **Hardware-accelerated GPU scheduling** **ON**.
   - **Reboot Windows** for HAGS to activate. *(You can verify HAGS status anytime using option `[7]` in `PERSIA-DZ.cmd`.)*
3. **Configure Windows Pagefile (Essential for 6 GB VRAM + 16 GB RAM with MFG x3):**
   - Press `Win + R` → run `sysdm.cpl` → **Advanced** tab → **Performance Settings** → **Advanced** → **Virtual memory Change**.
   - Uncheck *Automatically manage*, select drive `C:`, choose **Custom size**:
     - **Initial size:** `16384` MB
     - **Maximum size:** `32768` MB
   - Click **Set** → **OK** and reboot if prompted.

---

## 2. Download Required Open/Official Runtimes

Create the subfolders alongside `persia.exe` (or run **`PERSIA-DZ.cmd` → `[7]`** to create empty folders automatically):

### A. NVIDIA Streamline SDK (`streamline\`)
- **Official Source:** [NVIDIA-RTX/Streamline Releases](https://github.com/NVIDIA-RTX/Streamline/releases) (tested with **v2.14.16** — `streamline-sdk-v2.14.16.zip`).
- Extract from `bin\x64\` inside the SDK zip and copy **all 6 DLLs** into `streamline\`:
  - `sl.interposer.dll`
  - `sl.common.dll`
  - `sl.dlss_g.dll`
  - `sl.reflex.dll`
  - `sl.pcl.dll`
  - `nvngx_dlssg.dll`

### B. NVIDIA DLSS (`dlss\`)
- **Official Source:** [NVIDIA/DLSS Repository](https://github.com/NVIDIA/DLSS) (`lib\Windows_x86_64\rel\nvngx_dlss.dll`, tested with **310.9.16**).
- Copy into `dlss\`:
  - `nvngx_dlss.dll`
  - *(Optional for Ray Reconstruction)* `nvngx_dlssd.dll`

### C. MFG Unlocker — Enables 2x / 3x / 4x on RTX 20 / 30 / 40 (`mfg\`)
- **Source:** [dashdogy/MFG-Unlocker Releases](https://github.com/dashdogy/MFG-Unlocker/releases) (tested with **v1.7.3** — `MFGUnlocker-v1.7.3.zip`).
- Extract `MFGUnlocker.dll` into `mfg\`.
- **`PERSIA-DZ.cmd`** automatically detects `mfg\MFGUnlocker.dll` and exports:
  - `LARP_MFG_UNLOCKER=<folder>\mfg\MFGUnlocker.dll`
  - `LARP_STREAMLINE_DIR=<folder>\streamline`
  - `LARP_DLSS_PATH=<folder>\dlss`
  - `LARP_FRAME_GENERATION=3x` and `LARP_FRAME_GENERATOR=dlss` (user-selectable `off` / `2x` / `3x` / `4x` in option `[6]`).

### D. Optional (AMD / Intel GPUs & D3D12 Agility SDK)
- **FidelityFX (`fsr\`):** Download `amd_fidelityfx_loader_dx12.dll`, `amd_fidelityfx_upscaler_dx12.dll`, `amd_fidelityfx_framegeneration_dx12.dll` from [GPUOpen FidelityFX SDK](https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK) for Radeon/non-DLSS GPUs.
- **Direct3D 12 Agility SDK (`D3D12\`):** Microsoft Agility SDK `1.620.2` (`D3D12Core.dll`) if Windows 10/11 lacks Enhanced Barriers natively.

---

## 3. Exact Folder Layout Next to `persia.exe`

```text
PERSIA-DZ/
├── persia.exe
├── PERSIA-DZ.cmd
├── MFG_STREAMLINE_SETUP.md
├── presets/
│   ├── persia_rtx3050_6gb_mfg3x.ini
│   └── persia_rtx3050_6gb_native.ini
├── shader-replace/
├── dlss/                <- put nvngx_dlss.dll here
├── streamline/          <- put sl.interposer.dll, sl.common.dll, sl.dlss_g.dll, sl.reflex.dll, sl.pcl.dll, nvngx_dlssg.dll here
├── mfg/                 <- put MFGUnlocker.dll here (for RTX 20/30/40 MFG x3)
├── fsr/                 <- optional (AMD / Intel GPUs)
└── D3D12/               <- optional Agility SDK 1.620.2 (D3D12Core.dll)
```

---

## 4. Quick Launch & Flagship MFG x3 Preset

1. Run **`PERSIA-DZ.cmd`**.
2. Paste or drag-and-drop your GTA root folder (e.g. `C:\GTA`) when prompted (saved to `persia_config.cmd`).
3. *(Optional)* Choose **`[4] Apply Preset`** → **Flagship RTX 3050 6GB (MFG x3)** (backs up your old `settings.ini` to `settings.ini.bak` first; never touches saves).
4. Choose **`[1] Launch Game — Xbox Series S Mode`** (recommended for 6 GB VRAM) or **`[2] Xbox Series X Mode`** (8 GB+ GPUs).

---

## 5. Troubleshooting MFG x3

| Symptom | Fix |
|---|---|
| Only native FPS shows / MFG option grayed out | Check `PERSIA-DZ.cmd` → **`[7]`** to confirm **HAGS is ON** (Windows Settings + reboot) and all 6 DLLs are inside `streamline\`. |
| MFG capped at `2x` instead of `3x`/`4x` on RTX 3050 | Verify `mfg\MFGUnlocker.dll` exists and **MFG Unlocker = ON** in option `[6]`, and `LARP_MFG_STREAMLINE_MOST` is not set to `1`. |
| VRAM saturation / stutter with MFG x3 on 6 GB | Switch `FG_MODE` from `3x` to **`2x`** or **`off`** in option `[6]`, ensure **Pagefile is 16384–32768 MB**, and always use **`[1]` Xbox Series S Mode**. |
| Crash or black screen after changing FG settings | Test **`[4]` → Native (No FG)** preset first, verify **DLSS INT8 (`dlss-int8\`) is NOT mixed with `MFGUnlocker.dll`** (loading both crashes `sl.common` + NGX). |
| Missing VSH5 shaders or post-update hitch | Run option **`[8] Clear Shader Cache`** (clears `%LOCALAPPDATA%\larp\cache` only; never touches `data/` saves or `settings.ini`). |
