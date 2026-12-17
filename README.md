# PERSIA DZ v1.0 — Low-End PC Edition

**PERSIA DZ** is a Windows x64 performance, VRAM, and compatibility release engineered specifically for **6 GB VRAM GPUs** (such as **RTX 3050 6GB**), **6C/12T CPUs** (such as **Ryzen 5 5600**), and **16 GB RAM** systems.

**[💬 Join PERSIA DZ on Fluxer](https://fluxer.gg/sIda9ejI)** · **[☕ Support PERSIA DZ on Ko-fi](https://ko-fi.com/PERSIADEV)** · **[📦 Download Release v1.0](https://github.com/persia-dev-dz/PERSIA-DZ/releases/tag/v1.0)**

> **Legal Notice:** This repository and its release archive contain **no original game files, game assets, saves, caches, or proprietary NVIDIA/AMD/Microsoft DLLs**. Supply your own game copy. Required runtime DLLs are downloaded and SHA-256 verified directly on your PC by `PERSIA-DZ.cmd`.

---

## What `persia.exe` Improves

- **6 GB VRAM Spillover Protection (`PERSIA_6GB_16GB`):**
  - Tightened 6 GB card target headroom (`640 MiB` margin, ~88% budget) and added shared-RAM spill tracking (`> 96 MiB`) with 150 ms pressure sweeps so memory reclaim triggers before PCIe thrashing.
  - Hard-capped `Pool::Copies` allocations (`256 MiB` normal / `128 MiB` under pressure), tightened copy-slab slack (`16 MiB`), and added oldest-used-first LRU eviction (`let_go_idle_with_lru`) with fence-safe immediate drops.
  - Switched small-card buffer heaps to `32 MiB` chunks, capped idle free heaps at `64 MiB` (`trim_persia_free_heaps`), tightened kept mips (`96 MiB`), capped detile GPU scratch (`32 MiB` max), and enabled committed-heap residency tiers (`LARP_PERSIA_RESIDENCY`).
- **Sharp Foreground Roads, Cars & Trees:**
  - Protected mip bands 2 and 3 at `0` mip drop even under max pressure — no blurry foreground roads, vehicles, or foliage.
  - **VRS `1x2` OFF** by default (`LARP_PERSIA_VRS=0`) and **DLSS Preset K** ON by default.
- **6C/12T Streaming & Frame Generation Pacing:**
  - Raised non-hybrid 6C/12T DirectStorage workers (`2 -> 3` primaries) to reduce pop-in during high-speed driving while keeping background PSO workers at `THREAD_PRIORITY_BELOW_NORMAL`.
  - Fixed swapchain presentation (`resolve_present_params`) so native runs stay tear-free (`Present(1, 0)`), while **DLSS FG / MFG x3 / FSR FG / XeSS FG** never emit `ALLOW_TEARING` under default PERSIA rules, added `NON_PIXEL_SHADER_RESOURCE` to FG `PICTURE_REST` HUDless/output barriers, flushed deferred barriers before sharpening & FG guide captures, sanitized DLSS temporal frame-delta ms (`sanitize_frame_ms`), and halved background PSO wait spikes (`8 ms -> 4 ms`).
  - Integrated **`frame_pacer`** (`TimerPeriodGuard` 1 ms Windows multimedia timer during frame sleeps, waitable latency=1 swapchain when FG is off, configurable `ini/off/30/40/60` FPS cap, and dedicated present GPU timestamp tracking + optional `LARP_BENCHMARK_JSON` output) and **`vram_budget`** (DXGI `RegisterVideoMemoryBudgetChangeNotificationEvent` at 88% budget threshold + `ResidencyGroups` + `AliasedTransientPair`).
  - Kept experimental pass-mutators strictly opt-in (`0`) for crash-free stability.
- **Integrated Kerosene Mod Menu (`Alt+F7` / `RB + D-pad Left`):**
  - Pre-installed `mods\ViceHook.dll` + `mods\Kerosene.asi` (native VODKA loader, no `xinput1_4.dll` needed) with full permissive license notices in `licenses\`, toggleable ON/OFF (`LARP_NO_MODS=1`, plus a dedicated `[ 4 ] LAUNCH - NO-MODS BASELINE` mode) in `PERSIA-DZ.cmd`.
  - **Hotkey Isolation (`Alt + <key>`):** All Kerosene menu toggle & navigation keys require `Alt` (`Alt+F7` toggle — never `Alt+F4`, plus `Alt+Up/Down/Left/Right/Enter/Backspace/-`), keeping `Alt+Tab` / `Alt+F4` / `Alt+Esc` with Windows and bare `F9` (overlay) / `F10` (settings) / `F5`–`F8` cleanly with VODKA. When mods are loaded, `Alt+Enter` is reserved for mod Confirm (use `F10` -> Display mode or `LARP_NO_MODS=1` to toggle borderless/windowed).

---

## VODKA v0.7.5 vs PERSIA DZ v1.0

| Feature / Subsystem | VODKA v0.7.5 (Upstream) | PERSIA DZ v1.0 (`persia.exe`) |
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

## Quick Start (`PERSIA-DZ-v1.0-x64.rar`)

1. Download **`PERSIA-DZ-v1.0-x64.rar`** from **[Releases](https://github.com/persia-dev-dz/PERSIA-DZ/releases/tag/v1.0)** and extract it to a writable folder outside your game directory.
2. Run **`PERSIA-DZ.cmd`**:
   - **First-Run GPU Wizard (`NVIDIA` / `AMD` / `INTEL`):** Auto-configures recommended runtime settings and optionally applies `settings.ini` (always creating a `.bak` backup first).
   - **Path Setup:** Paste or drag-and-drop your game folder and `game_scarlett_master.exe`.
   - **Auto-Downloader (`[5] Configure -> [7] Runtimes & HAGS`):** Categorized SHA-256 verified downloader:
     - **Core:** Direct3D 12 Agility SDK 1.620.2, SDL3 3.4.20
     - **NVIDIA:** DLSS 310.9.16, Reflex 2 Frame Warp 310.7, Streamline 2.14.16, Universal MFG-Unlocker 1.7.3, DLSS Ray Reconstruction 310.9.16, DLSS 5 Neural Rendering 310.9.16 (RTX 50 signed & RTX 20/30/40 unsigned `openNR` in `dlss-nr-compat\`), DLSS INT8 Accelerator 0.4.3-bugfix2
     - **AMD:** FidelityFX 2.4.0 (`fsr\`)
     - **Intel:** XeSS 3.0.2 (`xess\`)
   - **Launch Modes:**
     - **`[ 1 ] LAUNCH - XBOX SERIES S`** — Best FPS for 6–8 GB GPUs.
     - **`[ 2 ] LAUNCH - XBOX SERIES X`** — Higher visual fidelity for 8 GB+ GPUs.
     - **`[ 3 ] PRESET PERSIA 30 FPS NICE`** — Applies `presets/persia_nice_30fps_6gb.ini` (`1920x1080`, `frame_rate = 30`, DLSS Performance Preset K, `0.18` RCAS, VRS OFF, Full textures, `frame_generation = 2x`) with automatic `.bak` backup and launches immediately.
     - **`[ 4 ] LAUNCH - NO-MODS BASELINE`** — Launches Series S cleanly with `LARP_NO_MODS=1` (zero mods loaded; restores DXGI/borderless `Alt+Enter`).
     - **`[ 5 ] CONFIGURE`** — GTA folder, MFG Unlocker toggle, Resolution up to 4K (`LARP_RESOLUTION`), GPU switcher, Runtime Options (`FG off/2x/3x/4x`, Profile, DLSS Preset, VRS, Async Compute, F9 Overlay, DLSS INT8 Mode, Mod Menu `Alt+F7` ON/OFF), Direct `settings.ini` Editor, Categorized Runtime Auto-Downloader, and Shader Cache Cleaner.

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

## Release Checksum

- `PERSIA-DZ-v1.0-x64.rar` SHA-256: `3D14D44443C2851E17FD6D0AADB80010D42E384C44D3DE774BE9A2449469A2E0`

---

## Community, Support & License

- **Fluxer:** https://fluxer.gg/sIda9ejI
- **Ko-fi:** https://ko-fi.com/PERSIADEV
- **License:** GNU General Public License v3.0 ([`LICENSE`](LICENSE)) — Fork of [`skuza-oss/vodka`](https://github.com/skuza-oss/vodka).
