# PERSIA DZ v1.0 — Low-End PC Edition

**PERSIA DZ** is a Windows x64 performance, VRAM, and compatibility release engineered specifically for **6 GB VRAM GPUs** (such as **RTX 3050 6GB**), **6C/12T CPUs** (such as **Ryzen 5 5600**), and **16 GB RAM** systems.

**[💬 Join PERSIA DZ on Fluxer](https://fluxer.gg/sIda9ejI)** · **[☕ Support PERSIA DZ on Ko-fi](https://ko-fi.com/PERSIADEV)** · **[📦 Download Release v1.0](https://github.com/persia-dev-dz/PERSIA-DZ/releases/tag/v1.0)**

> **Legal Notice:** This repository and its release archive contain **no original game files, game assets, saves, caches, or proprietary NVIDIA/AMD/Microsoft DLLs**. Supply your own game copy. Required runtime DLLs are downloaded and SHA-256 verified directly on your PC by `PERSIA-DZ.cmd`.

---

## What `persia.exe` Improves

- **6 GB VRAM Spillover Protection (`PERSIA_6GB_16GB`):**
  - Tightened 6 GB card target headroom (`450 MiB` margin) and added shared-RAM spill tracking (`> 192 MiB`) so memory pressure reactions trigger before severe PCIe thrashing.
  - Hard-capped `Pool::Copies` allocations (`256 MiB` normal / `128 MiB` under pressure), tightened copy-slab slack (`16 MiB`), and added oldest-used-first LRU eviction (`let_go_idle_with_lru`) with fence-safe immediate drops.
  - Switched small-card buffer heaps to `32 MiB` chunks, added multi-heap idle drain (`trim_persia_free_heaps`), tightened kept mips (`96 MiB`), capped detile GPU scratch (`32 MiB` max), and enabled committed-heap residency tiers (`LARP_PERSIA_RESIDENCY`).
- **Sharp Foreground Roads, Cars & Trees:**
  - Protected mip bands 2 and 3 at `0` mip drop even under max pressure — no blurry foreground roads, vehicles, or foliage.
  - **VRS `1x2` OFF** by default (`LARP_PERSIA_VRS=0`) and **DLSS Preset K** ON by default.
- **6C/12T Streaming & Frame Generation Pacing:**
  - Raised non-hybrid 6C/12T DirectStorage workers (`2 -> 3` primaries) to reduce pop-in during high-speed driving while keeping background PSO workers at `THREAD_PRIORITY_BELOW_NORMAL`.
  - Fixed swapchain presentation (`resolve_present_params`) so native runs stay tear-free (`Present(1, 0)`), while **DLSS FG / MFG x3** hands presentation timing cleanly to Streamline / MFG-Unlocker.
  - Kept experimental pass-mutators strictly opt-in (`0`) for crash-free stability.

---

## VODKA v0.7.5 vs PERSIA DZ v1.0

| Feature / Subsystem | VODKA v0.7.5 (Upstream) | PERSIA DZ v1.0 (`persia.exe`) |
|---|---|---|
| **Target Hardware** | Mid / High-End (8 GB+ VRAM) | **6 GB VRAM** (RTX 3050 6GB) + **6C/12T CPU** + **16 GB RAM** |
| **VRAM Margin & Shared Spill** | Default `160 MiB` margin | **`450 MiB` margin** + shared-RAM spill guard (`> 192 MiB`) before PCIe thrashing |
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
   - **Auto-Downloader (`[4] Configure -> [7] Runtimes & HAGS`):** Downloads and SHA-256 verifies official **SDL3**, **D3D12 Agility SDK**, **NVIDIA DLSS**, **Streamline 2.14.16**, **MFG-Unlocker v1.7.3**, and **AMD FidelityFX (`fsr\`)** directly to your folder.
   - **Launch Modes:**
     - **`[ 1 ] LAUNCH - XBOX SERIES S`** — Best FPS for 6–8 GB GPUs.
     - **`[ 2 ] LAUNCH - XBOX SERIES X`** — Higher visual fidelity for 8 GB+ GPUs.
     - **`[ 3 ] PRESET PERSIA FOR RTX 3050`** — Applies `presets/persia_rtx3050_6gb_mfg3x.ini` (1080p, DLSS Performance Preset K, VRS OFF, MFG x3) with automatic `.bak` backup and launches immediately.
     - **`[ 4 ] CONFIGURE`** — GTA folder, MFG Unlocker toggle, Resolution up to 4K (`LARP_RESOLUTION`), GPU switcher, Runtime Options (`FG off/2x/3x/4x`, Profile, DLSS Preset, VRS, Async Compute, F9 Overlay), Direct `settings.ini` Editor, Runtime Auto-Downloader, and Shader Cache Cleaner.

---

## Requirements (Windows x64)

- **OS:** Windows 10 / 11 64-bit.
- **CPU:** x86-64-v3 (AVX2).
- **GPU:** Direct3D 12 GPU with Shader Model 6.6, Resource Binding Tier 3, and 32-lane waves (NVIDIA GeForce RTX recommended for DLSS + MFG x3; AMD Radeon RX supported via FSR).
- **For MFG x3 on RTX 20/30:** Enable **Hardware-Accelerated GPU Scheduling (HAGS)** in Windows Graphics Settings and set a **16384–32768 MB Windows Pagefile** (see [`MFG_STREAMLINE_SETUP.md`](MFG_STREAMLINE_SETUP.md)).

---

## Included Presets

- [`presets/persia_rtx3050_6gb_mfg3x.ini`](presets/persia_rtx3050_6gb_mfg3x.ini) — RTX 3050 6GB flagship preset (`1920x1080`, DLSS Performance, Preset K, VRS OFF, Draw Scale `80%`, `frame_generation = 3x`).
- [`presets/persia_rtx3050_6gb_native.ini`](presets/persia_rtx3050_6gb_native.ini) — Native preset (`frame_generation = off`) for native runs or AMD/GTX GPUs.

---

## Release Checksum

- `PERSIA-DZ-v1.0-x64.rar` SHA-256: `D0CC75AFE92888AEEE0D58400F257AA9CECF9A1E3C138D726721AC17DCEC146C`

---

## Community, Support & License

- **Fluxer:** https://fluxer.gg/sIda9ejI
- **Ko-fi:** https://ko-fi.com/PERSIADEV
- **License:** GNU General Public License v3.0 ([`LICENSE`](LICENSE)) — Fork of [`skuza-oss/vodka`](https://github.com/skuza-oss/vodka).
