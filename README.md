# PERSIA DZ (VODKA v0.7.7 Base) — Low-End PC Edition

**PERSIA DZ** is a Windows x64 performance, VRAM, RAM, and compatibility fork built on **VODKA v0.7.7 (`6a4f304`)** and engineered specifically for **6 GB VRAM GPUs** (such as **RTX 3050 6GB**), **6C/12T CPUs** (such as **Ryzen 5 5600**), and **16 GB RAM** systems.

**[💬 Join PERSIA DZ on Fluxer](https://fluxer.gg/sIda9ejI)** · **[☕ Support PERSIA DZ on Ko-fi](https://ko-fi.com/PERSIADEV)** · **[📦 Download Release v1.5](https://github.com/persia-dev-dz/PERSIA-DZ/releases/tag/v1.5)**

> **Legal Notice:** This repository and its release archive contain **no original game files, game assets, saves, caches, or proprietary NVIDIA/AMD/Microsoft DLLs**. Supply your own game copy. Required runtime DLLs are downloaded and SHA-256 verified directly on your PC by `PERSIA-DZ.cmd`.

---

## What `persia.exe` Improves

- **VODKA v0.7.7 Core Inherited Intact:**
  - Slot-reusing 4 MiB producer-segregated copy slabs (`LARP_COPY_SLAB_REUSE`), wait-free prebuilt BLAS compaction + 4 MiB RT slabs, DirectStorage ZLIB disk cache, `Wave32` pixel lane masking, extended sun-tile guard, and `VSH5` per-profile shader digests.
- **6 GB VRAM Spillover Protection (`PERSIA_6GB_16GB`) & Open-Issue Fixes:**
  - Reclaims cold refillable `Pool::Textures` entries (`retire_cold_placed_textures`, `vodka#4053`) and cleanly rejects degenerate 0-element raw UAVs (`vodka#4015`).
  - Explicit WDDM `SetResidencyPriority` tiers (`HIGH` for card heaps, `LOW` for `Upload`/`ReadBack`/`Shared`), ReBAR `GPU_UPLOAD` headroom guard (`< 78%` local VRAM), and periodic trim when `shared > 192 MiB` or `local > 85%`.
- **Sharp Foreground Roads, Cars & Trees:**
  - **VRS `1x2` OFF** by default (`LARP_PERSIA_VRS=0`) and **DLSS Preset K** ON by default.
  - **8x Anisotropy Cap (`LARP_PERSIA_MAX_ANISO=8`)** on `PERSIA_6GB_16GB` and guarded `DiscardResource` (`LARP_PERSIA_DISCARD_RT=1`) to save 128-bit GDDR6 bandwidth.
- **CPU, Low-RAM & Frame-Time Optimizations:**
  - Per-stage CPU profiler (`LARP_CPU_PROFILE=1` / `LARP_BENCHMARK_JSON`), 64-byte Zen 3 cache-line padding (`hostmem.rs`, `frame_pacer.rs`), `CREATE_WAITABLE_TIMER_HIGH_RESOLUTION` frame pacer, and O(1) `DIRTY_CARD_CLOSED` submission indexing.
  - Closed-loop **Dynamic Resolution Scaling** (`LARP_PERSIA_DRS`, default ON on `PERSIA_6GB_16GB`) driven by the real `G:` GPU frame timer (`0.50`–`0.67`, 10-frame EMA, 6/24-frame hysteresis, 15-frame cooldown).
  - **RT Compaction & Budgeting** (`LARP_PERSIA_RT_COMPACT=1`, `MINIMIZE_MEMORY` on static BLAS + 3-frame staggered non-TLAS refits).
  - **Automated 2-Stage LLVM PGO (`scripts/build-pgo.ps1`):** Run `.\scripts\build-pgo.ps1 -Stage instrument`, play ~2 minutes, then run `.\scripts\build-pgo.ps1 -Stage optimize`.
  - Integrated **`frame_pacer`** (`TimerPeriodGuard`, waitable latency=1 swapchain when FG is off, tear-free `Present(1, 0)`, and full-frame `G:` GPU timer) and **`vram_budget`** (`RegisterVideoMemoryBudgetChangeNotificationEvent`).
- **DLSS 5, AMD FidelityFX 2.4.0 & Intel XeSS 3.0.2 Support:**
  - **DLSS 5 Neural Rendering (`neural_rendering` / `neural_rendering_scale`):** Supports NVIDIA-signed `dlss\nvngx_dlssnr.dll` (RTX 50) and hash-pinned `openNR` `dlss-nr-compat\nvngx_dlssnr.dll` (RTX 20/30/40, driver `>= 610.88`).
  - **AMD & Intel Community Runtimes:** `PERSIA-DZ.cmd` categorizes and SHA-256 verifies **AMD FidelityFX 2.4.0** (`fsr\`) and **Intel XeSS 3.0.2** (`xess\`) alongside **Core** and **NVIDIA** packs.
- **Integrated Kerosene Mod Menu (`Alt+F7` / `RB + D-pad Left`) & Isolated Hotkeys (v1.5):**
  - Toggleable directly inside `CONFIGURE -> [ 9 ] MODS (Alt+F7) : ON / OFF` (`LARP_NO_MODS=1` when `OFF`).
  - **Total Hotkey Isolation (`RealUser32` + `Alt + <key>`):** Resolves clean Win32 `GetAsyncKeyState` / `GetKeyState` / `RegisterHotKey` pointers bypassing Kerosene/ViceHook IAT hooks, and unmasks `Alt+<key>` cleanly to single-key mod binds (`Alt+F7` toggle, `Alt+Arrows/Enter/Backspace/-` navigation) so bare `F5`–`F10` stay 100% with VODKA (`F9` overlay, `F10` settings) and character visibility/rendering is preserved.

---

## VODKA v0.7.7 vs PERSIA DZ

| Feature / Subsystem | VODKA v0.7.5 (Upstream) | PERSIA DZ v1.5 (`persia.exe`) |
|---|---|---|
| **Target Hardware** | Mid / High-End (8 GB+ VRAM) | **6 GB VRAM** (RTX 3050 6GB) + **6C/12T CPU** + **16 GB RAM** |
| **VRAM Margin & Shared Spill** | Default `160 MiB` margin | **`640 MiB` margin** + shared-RAM spill guard (`> 96 MiB`) with 150 ms pressure sweeps |
| **`Pool::Copies` Cap & Eviction** | Larger / unconstrained copies pool | **Hard cap `256 MiB`** (`128 MiB` under pressure) + `16 MiB` slack + LRU eviction (`let_go_idle_with_lru`) |
| **Buffer Heaps, Mips & Detile** | Standard allocation sizes | **`32 MiB` buffer heaps**, `trim_persia_free_heaps`, **`96 MiB` kept mips**, **`32 MiB` max** detile scratch |
| **Residency Priority** | Standard | **Committed-heap residency tiers** (`LARP_PERSIA_RESIDENCY`: HIGH for RT/DS/Work, LOW for Upload/Staging) |
| **Foreground Textures (Roads/Cars)** | Can drop mip detail under pressure | **Band 2 & 3 locked at `0` mip drop** — sharp foreground roads, vehicles, and trees |
| **VRS & DLSS Preset** | Standard defaults | **VRS `1x2` OFF** (zero pixelation) + **DLSS Preset K** ON by default |
| **6C/12T Streaming (Ryzen 5 5600)** | 2 DirectStorage primaries | **3 primaries** + faster urgent wakeup (reduced high-speed pop-in), PSO workers `BELOW_NORMAL` |
| **VSync / Tear-Free & MFG x3** | Standard present | **`Present(1, 0)` tear-free** when FG is OFF + clean hand-off to **Streamline / MFG-Unlocker** when FG/MFG is active |
| **Experimental Mutators** | Opt-in / mixed | **`0` by default** (`DISCARD_RT`, `HALF_RATE`, `RT_THROTTLE`, `FP16_OPT`, `DRS`) for crash-safe stability |
| **Launcher & Presets** | `vodka-launcher.exe` | **`PERSIA-DZ.cmd`** (GPU Wizard, SHA-256 Auto-Downloader, Direct INI Editor, RTX 3050 6GB Presets) |
| **Saves & Cache Compatibility** | `%LOCALAPPDATA%\larp\...` | **100% compatible** (`%LOCALAPPDATA%\larp\data`, `cache`, `bindings.ini`, `LARP_*`) |

---

## Quick Start (`PERSIA-DZ-v1.5`)

1. Download **`PERSIA-DZ-v1.5-Universal-x64.zip`** (or **`PERSIA-DZ-v1.5-AMD-Zen3-Ryzen5000+.zip`** for Ryzen 5000+) from **[Releases](https://github.com/persia-dev-dz/PERSIA-DZ/releases/tag/v1.5)** and extract it to a writable folder outside your game directory.
2. Run **`PERSIA-DZ.cmd`**:
   - **First-Run GPU Wizard (`NVIDIA` / `AMD` / `INTEL`):** Sets vendor defaults without forcing presets onto `settings.ini`, and offers to download & SHA-256 verify Core + your GPU's runtimes (DLSS/Streamline/MFG for NVIDIA, FidelityFX 2.4.0 for AMD, XeSS 3.0.2 for Intel).
   - **Path Setup:** Paste or drag-and-drop your game folder and `game_scarlett_master.exe`.
   - **Auto-Downloader (`[3] Configure -> [7] Runtimes & HAGS`):** Categorized SHA-256 verified downloader:
     - **Core:** Direct3D 12 Agility SDK 1.620.2, SDL3 3.4.20
     - **NVIDIA:** DLSS 310.9.16, Reflex 2 Frame Warp 310.7, Streamline 2.14.16, Universal MFG-Unlocker 1.7.3, DLSS Ray Reconstruction 310.9.16, DLSS 5 Neural Rendering 310.9.16 (RTX 50 signed & RTX 20/30/40 unsigned `openNR` in `dlss-nr-compat\`, requires driver `>= 610.88`), DLSS INT8 Accelerator 0.4.3-bugfix2
     - **AMD:** FidelityFX 2.4.0 (`fsr\`)
     - **Intel:** XeSS 3.0.2 (`xess\`)
   - **Main Menu (`PERSIA-DZ.cmd`):**
     - **`[ 1 ] LAUNCH - XBOX SERIES S`** — Best FPS for 6–8 GB GPUs.
     - **`[ 2 ] LAUNCH - XBOX SERIES X`** — Higher visual fidelity for 8 GB+ GPUs.
     - **`[ P ] PRE-WARM SHADERS`** — Pre-compiles shader & D3D12 pipeline cache cleanly before playing.
     - **`[ 3 ] CONFIGURE`** — GTA folder, MFG Unlocker toggle, Resolution up to 4K (`LARP_RESOLUTION`), GPU switcher, Runtime Options (`FG`, Profile, DLSS Preset, VRS, Async Compute, F9 Overlay, DLSS INT8, FPS Cap, Reflex 2 Warp), Direct `settings.ini` Editor (incl. `neural_rendering` / DLSS 5), Categorized Runtime Auto-Downloader, Shader Cache Cleaner, and **`[ 9 ] MODS (Alt+F7) : ON / OFF`**.

---

## Requirements (Windows x64)

- **OS:** Windows 10 / 11 64-bit.
- **CPU:** x86-64-v3 (AVX2).
- **GPU:** Direct3D 12 GPU with Shader Model 6.6, Resource Binding Tier 3, and 32-lane waves (NVIDIA GeForce RTX recommended for DLSS + MFG x3; AMD Radeon RX supported via FSR).
- **For MFG x3 on RTX 20/30:** Enable **Hardware-Accelerated GPU Scheduling (HAGS)** in Windows Graphics Settings and set a **16384–32768 MB Windows Pagefile** (see [`MFG_STREAMLINE_SETUP.md`](MFG_STREAMLINE_SETUP.md)).

---

## Included Presets

- [`presets/persia_rtx3050_6gb_mfg3x.ini`](presets/persia_rtx3050_6gb_mfg3x.ini) — RTX 3050 6GB flagship preset (`1920x1080`, DLSS Performance, Preset K, VRS OFF, Draw Scale `80%`, `frame_generation = 3x`).
- [`presets/persia_nice_30fps_6gb.ini`](presets/persia_nice_30fps_6gb.ini) — 30 FPS Nice Quality preset (`1920x1080`, `frame_rate = 30`, `frame_generation = 2x`, DLSS Balanced `1120x624` Preset K, `upscaler_sharpening = 0.16` RCAS, VRS OFF, Reflex 2 OFF, `directional_screen_space_shadow_quality = 1`).
- [`presets/persia_maxfps_6gb.ini`](presets/persia_maxfps_6gb.ini) — Max FPS 6 GB preset (`1920x1080`, `frame_rate = 30`, `frame_generation = 2x`, DLSS Performance `960x544` Preset K, `upscaler_sharpening = 0.18` RCAS, VRS OFF, Reflex 2 OFF).
- [`presets/persia_rtx3050_6gb_native.ini`](presets/persia_rtx3050_6gb_native.ini) — Native preset (`frame_generation = off`) for native runs or AMD/GTX GPUs.

---

## Checksums

See `SHA256SUMS.txt` in the v1.5 release assets.

---

## Community, Support & License

- **Fluxer:** https://fluxer.gg/sIda9ejI
- **Ko-fi:** https://ko-fi.com/PERSIADEV
- **License:** GNU General Public License v3.0 ([`LICENSE`](LICENSE)) — Fork of [`skuza-oss/vodka`](https://github.com/skuza-oss/vodka).
