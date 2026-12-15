//! Hardware-aware capability detection and low-memory profile policy (`PERSIA_6GB_16GB`).
//!
//! Detects real DXGI/D3D12 adapter capabilities, DXGI local/non-local budgets, host
//! physical RAM / commit headroom, and CPU logical threads without altering user graphics
//! settings (`settings.ini`, resolution, texture quality, VSync, or DLSS mode).

use std::sync::OnceLock;

use windows::Win32::Graphics::Direct3D12::{
    D3D12_FEATURE_DATA_D3D12_OPTIONS1, D3D12_FEATURE_DATA_D3D12_OPTIONS5,
    D3D12_FEATURE_DATA_D3D12_OPTIONS6, D3D12_FEATURE_DATA_D3D12_OPTIONS7, ID3D12Device,
};
use windows::Win32::Graphics::Dxgi::{
    DXGI_ADAPTER_DESC1, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL,
    DXGI_QUERY_VIDEO_MEMORY_INFO, IDXGIAdapter3,
};

const MIB: u64 = 1 << 20;
const GIB: u64 = 1 << 30;

/// Thresholds for automatic `PERSIA_6GB_16GB` activation in `ProfileMode::Auto`.
const AUTO_LOW_VRAM_THRESHOLD_BYTES: u64 = 6656 * MIB; // 6.5 GiB: covers 6 GB cards, spares 8 GB+
const AUTO_LOW_RAM_THRESHOLD_BYTES: u64 = 18 * GIB;    // 18 GiB: covers 16 GB RAM, spares 24/32 GB+

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProfileMode {
    Auto,
    Persia6Gb16Gb,
    Standard,
    Off,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProfileId {
    Persia6Gb16Gb,
    Standard,
}

impl ProfileId {
    pub fn as_str(self) -> &'static str {
        match self {
            ProfileId::Persia6Gb16Gb => "PERSIA_6GB_16GB",
            ProfileId::Standard => "STANDARD",
        }
    }
}

#[derive(Debug, Clone)]
pub struct HardwareCapabilities {
    pub vendor_id: u32,
    pub device_id: u32,
    pub adapter_name: String,
    pub dedicated_vram_bytes: u64,
    pub shared_system_memory_bytes: u64,
    pub dxgi_local_budget_bytes: u64,
    pub dxgi_local_usage_bytes: u64,
    pub dxgi_nonlocal_budget_bytes: u64,
    pub dxgi_nonlocal_usage_bytes: u64,
    pub total_physical_ram_bytes: u64,
    pub avail_physical_ram_bytes: u64,
    pub avail_commit_bytes: u64,
    pub cpu_logical_threads: usize,
    pub wave_lane_min: u32,
    pub wave_lane_max: u32,
    pub raytracing_tier: u32,
    pub mesh_shader_tier: u32,
    pub vrs_tier: u32,
    pub nvidia_vendor: bool,
    pub amd_vendor: bool,
    pub dlss_sr_capable: bool,
    pub native_dlss_fg_capable: bool,
    pub fsr_capable: bool,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct BudgetPolicy {
    pub vram_margin_least_bytes: u64,
    pub stream_reserve_bytes: u64,
    pub copies_budget_share_pct: u8,
    pub upload_staging_cap_bytes: u64,
    pub ram_floor_bytes: u64,
    pub max_worker_threads: usize,
    /// Must remain `false`: VODKA never silently downgrades user graphics settings.
    pub allow_auto_quality_downgrade: bool,
}

#[derive(Debug, Clone)]
pub struct ProfileSnapshot {
    pub mode: ProfileMode,
    pub active: ProfileId,
    pub capabilities: HardwareCapabilities,
    pub policy: BudgetPolicy,
}

static SNAPSHOT: OnceLock<ProfileSnapshot> = OnceLock::new();
static VRS_TIER: std::sync::atomic::AtomicU32 = std::sync::atomic::AtomicU32::new(0);

/// Returns the detected D3D12 Variable Rate Shading tier (0 = unsupported, 1 = Tier 1, 2 = Tier 2).
#[allow(dead_code)]
pub(crate) fn vrs_tier() -> u32 {
    VRS_TIER.load(std::sync::atomic::Ordering::Relaxed)
}

pub(crate) fn parse_vrs_mode(raw: Option<&str>, _persia_active: bool) -> u8 {
    match raw.map(str::trim) {
        Some("0" | "off" | "false" | "OFF" | "FALSE") => 0,
        Some("1" | "on" | "true" | "ON" | "TRUE") => 1,
        Some("2") => 2,
        _ => 0,
    }
}

/// Returns the active VRS mode (`0` = off/1x1 default, `1` = opt-in 1x2, `2` = opt-in 2x2).
#[allow(dead_code)]
pub(crate) fn vrs_mode() -> u8 {
    static RAW: OnceLock<Option<String>> = OnceLock::new();
    let raw = RAW.get_or_init(|| std::env::var("LARP_PERSIA_VRS").ok());
    let persia = current().is_some_and(|p| p.active == ProfileId::Persia6Gb16Gb);
    parse_vrs_mode(raw.as_deref(), persia)
}

pub fn parse_profile_mode(raw: Option<&str>) -> ProfileMode {
    match raw.map(|s| s.trim().to_ascii_lowercase()).as_deref() {
        None | Some("") | Some("auto") => ProfileMode::Auto,
        Some("persia" | "persia_6gb_16gb" | "6gb_16gb" | "6gb") => ProfileMode::Persia6Gb16Gb,
        Some("standard" | "default" | "high") => ProfileMode::Standard,
        Some("off" | "0" | "false" | "disable") => ProfileMode::Off,
        Some(_) => ProfileMode::Auto,
    }
}

pub fn select_profile(mode: ProfileMode, caps: &HardwareCapabilities) -> ProfileId {
    match mode {
        ProfileMode::Persia6Gb16Gb => ProfileId::Persia6Gb16Gb,
        ProfileMode::Standard | ProfileMode::Off => ProfileId::Standard,
        ProfileMode::Auto => {
            let low_vram =
                caps.dedicated_vram_bytes > 0 && caps.dedicated_vram_bytes <= AUTO_LOW_VRAM_THRESHOLD_BYTES;
            let low_ram =
                caps.total_physical_ram_bytes > 0 && caps.total_physical_ram_bytes <= AUTO_LOW_RAM_THRESHOLD_BYTES;
            if low_vram || low_ram {
                ProfileId::Persia6Gb16Gb
            } else {
                ProfileId::Standard
            }
        }
    }
}

pub fn build_policy(active: ProfileId, caps: &HardwareCapabilities) -> BudgetPolicy {
    let threads = caps.cpu_logical_threads.max(1);
    match active {
        ProfileId::Persia6Gb16Gb => BudgetPolicy {
            vram_margin_least_bytes: 160 * MIB,
            stream_reserve_bytes: 192 * MIB,
            copies_budget_share_pct: 8,
            upload_staging_cap_bytes: 128 * MIB,
            ram_floor_bytes: 2 * GIB,
            max_worker_threads: threads.min(8),
            allow_auto_quality_downgrade: false,
        },
        ProfileId::Standard => BudgetPolicy {
            vram_margin_least_bytes: 160 * MIB,
            stream_reserve_bytes: 256 * MIB,
            copies_budget_share_pct: 20,
            upload_staging_cap_bytes: 256 * MIB,
            ram_floor_bytes: 2 * GIB,
            max_worker_threads: threads,
            allow_auto_quality_downgrade: false,
        },
    }
}

pub fn build_snapshot(mode: ProfileMode, caps: HardwareCapabilities) -> ProfileSnapshot {
    let active = select_profile(mode, &caps);
    let policy = build_policy(active, &caps);
    ProfileSnapshot {
        mode,
        active,
        capabilities: caps,
        policy,
    }
}

fn query_host_ram() -> (u64, u64, u64) {
    use windows_sys::Win32::System::SystemInformation::{GlobalMemoryStatusEx, MEMORYSTATUSEX};
    // SAFETY: plain zeroed Win32 struct with `dwLength` initialized.
    let mut m: MEMORYSTATUSEX = unsafe { std::mem::zeroed() };
    m.dwLength = std::mem::size_of::<MEMORYSTATUSEX>() as u32;
    if unsafe { GlobalMemoryStatusEx(&mut m) } != 0 {
        (m.ullTotalPhys, m.ullAvailPhys, m.ullAvailPageFile)
    } else {
        (0, 0, 0)
    }
}

/// Probes real hardware capabilities once at host D3D12 device initialization and publishes
/// the active profile snapshot.
pub(crate) fn init_from_host(
    device: &ID3D12Device,
    adapter: Option<&IDXGIAdapter3>,
    desc: &DXGI_ADAPTER_DESC1,
    o1: &D3D12_FEATURE_DATA_D3D12_OPTIONS1,
    o5: &D3D12_FEATURE_DATA_D3D12_OPTIONS5,
    o6: &D3D12_FEATURE_DATA_D3D12_OPTIONS6,
    o7: &D3D12_FEATURE_DATA_D3D12_OPTIONS7,
) -> &'static ProfileSnapshot {
    SNAPSHOT.get_or_init(|| {
        let mut local = DXGI_QUERY_VIDEO_MEMORY_INFO::default();
        let mut nonlocal = DXGI_QUERY_VIDEO_MEMORY_INFO::default();
        if let Some(a) = adapter {
            // SAFETY: valid IDXGIAdapter3 interface and output structs.
            unsafe {
                let _ = a.QueryVideoMemoryInfo(0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, &mut local);
                let _ = a.QueryVideoMemoryInfo(0, DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL, &mut nonlocal);
            }
        }
        let (total_ram, avail_ram, avail_commit) = query_host_ram();
        let nvidia = desc.VendorId == 0x10de;
        let amd = desc.VendorId == 0x1002;
        let name = String::from_utf16_lossy(&desc.Description)
            .trim_end_matches('\0')
            .to_owned();
        let _ = device;

        let caps = HardwareCapabilities {
            vendor_id: desc.VendorId,
            device_id: desc.DeviceId,
            adapter_name: name,
            dedicated_vram_bytes: desc.DedicatedVideoMemory as u64,
            shared_system_memory_bytes: desc.SharedSystemMemory as u64,
            dxgi_local_budget_bytes: local.Budget,
            dxgi_local_usage_bytes: local.CurrentUsage,
            dxgi_nonlocal_budget_bytes: nonlocal.Budget,
            dxgi_nonlocal_usage_bytes: nonlocal.CurrentUsage,
            total_physical_ram_bytes: total_ram,
            avail_physical_ram_bytes: avail_ram,
            avail_commit_bytes: avail_commit,
            cpu_logical_threads: std::thread::available_parallelism().map_or(1, |n| n.get()),
            wave_lane_min: o1.WaveLaneCountMin,
            wave_lane_max: o1.WaveLaneCountMax,
            raytracing_tier: o5.RaytracingTier.0 as u32,
            mesh_shader_tier: o7.MeshShaderTier.0 as u32,
            vrs_tier: o6.VariableShadingRateTier.0 as u32,
            nvidia_vendor: nvidia,
            amd_vendor: amd,
            dlss_sr_capable: nvidia && crate::dlss::on(),
            native_dlss_fg_capable: false,
            fsr_capable: crate::fsr::ready(),
        };

        let mode = parse_profile_mode(std::env::var("LARP_HARDWARE_PROFILE").ok().as_deref());
        let snap = build_snapshot(mode, caps);
        VRS_TIER.store(snap.capabilities.vrs_tier, std::sync::atomic::Ordering::Relaxed);
        larp_shader::emit::set_host_persia_profile(snap.active == ProfileId::Persia6Gb16Gb);
        let active_vrs_mode = parse_vrs_mode(
            std::env::var("LARP_PERSIA_VRS").ok().as_deref(),
            snap.active == ProfileId::Persia6Gb16Gb,
        );
        tracing::info!(
            profile = snap.active.as_str(),
            mode = ?snap.mode,
            adapter = %snap.capabilities.adapter_name,
            dedicated_vram_mib = snap.capabilities.dedicated_vram_bytes >> 20,
            dxgi_local_budget_mib = snap.capabilities.dxgi_local_budget_bytes >> 20,
            total_ram_mib = snap.capabilities.total_physical_ram_bytes >> 20,
            avail_ram_mib = snap.capabilities.avail_physical_ram_bytes >> 20,
            cpu_threads = snap.capabilities.cpu_logical_threads,
            rt_tier = snap.capabilities.raytracing_tier,
            mesh_tier = snap.capabilities.mesh_shader_tier,
            vrs_tier = snap.capabilities.vrs_tier,
            vrs_mode = active_vrs_mode,
            copies_share_pct = snap.policy.copies_budget_share_pct,
            upload_staging_cap_mib = snap.policy.upload_staging_cap_bytes >> 20,
            allow_auto_quality_downgrade = snap.policy.allow_auto_quality_downgrade,
            "hardware profile initialized"
        );
        snap
    })
}

/// Returns the published hardware profile snapshot, if initialized.
pub fn current() -> Option<&'static ProfileSnapshot> {
    SNAPSHOT.get()
}

/// Returns `true` when `PERSIA_6GB_16GB` is active.
pub fn is_persia() -> bool {
    current().is_some_and(|p| p.active == ProfileId::Persia6Gb16Gb)
}

/// Returns a human-readable startup summary of active `PERSIA` limits.
pub fn startup_summary() -> Option<String> {
    let snap = current()?;
    if snap.active == ProfileId::Persia6Gb16Gb {
        let vram_mb = snap.capabilities.dedicated_vram_bytes >> 20;
        let budget_mb = snap.capabilities.dxgi_local_budget_bytes >> 20;
        let target_mb = budget_mb.saturating_sub(450);
        let ram_mb = snap.capabilities.total_physical_ram_bytes >> 20;
        let copy_cap_mb = if crate::cardmem::persia_pressured() { 128 } else { 256 };
        Some(format!(
            "PERSIA 6GB/16GB profile active | VRAM {vram_mb} MiB (budget {budget_mb} MiB, target {target_mb} MiB / 450 MiB headroom) | RAM {ram_mb} MiB | copy_cap={copy_cap_mb} MiB | heaps=32 MiB+reclaim | VRS=OFF | DLSS=PresetK | residency=High/Low | pso_wait=8 ms"
        ))
    } else {
        Some(format!(
            "PERSIA profile {} | VRS=OFF | DLSS=PresetK | residency=default",
            snap.active.as_str()
        ))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_caps(vram_mib: u64, ram_gib: u64, threads: usize) -> HardwareCapabilities {
        HardwareCapabilities {
            vendor_id: 0x10de,
            device_id: 0x2584,
            adapter_name: "NVIDIA GeForce RTX 3050".to_owned(),
            dedicated_vram_bytes: vram_mib * MIB,
            shared_system_memory_bytes: 8 * GIB,
            dxgi_local_budget_bytes: 5234 * MIB,
            dxgi_local_usage_bytes: 0,
            dxgi_nonlocal_budget_bytes: 7 * GIB,
            dxgi_nonlocal_usage_bytes: 0,
            total_physical_ram_bytes: ram_gib * GIB,
            avail_physical_ram_bytes: (ram_gib / 2) * GIB,
            avail_commit_bytes: (ram_gib / 2) * GIB,
            cpu_logical_threads: threads,
            wave_lane_min: 32,
            wave_lane_max: 32,
            raytracing_tier: 11,
            mesh_shader_tier: 10,
            vrs_tier: 1,
            nvidia_vendor: true,
            amd_vendor: false,
            dlss_sr_capable: true,
            native_dlss_fg_capable: false,
            fsr_capable: false,
        }
    }

    #[test]
    fn auto_profile_selects_persia_for_6gb_16gb_and_standard_for_high_end() {
        let rtx3050 = sample_caps(6002, 16, 12);
        assert_eq!(select_profile(ProfileMode::Auto, &rtx3050), ProfileId::Persia6Gb16Gb);

        let high_end = sample_caps(12288, 32, 16);
        assert_eq!(select_profile(ProfileMode::Auto, &high_end), ProfileId::Standard);
    }

    #[test]
    fn explicit_overrides_and_vrs_default_off() {
        let rtx3050 = sample_caps(6002, 16, 12);
        assert_eq!(select_profile(ProfileMode::Off, &rtx3050), ProfileId::Standard);
        assert_eq!(select_profile(ProfileMode::Standard, &rtx3050), ProfileId::Standard);

        assert_eq!(parse_vrs_mode(None, false), 0);
        assert_eq!(parse_vrs_mode(None, true), 0);
        assert_eq!(parse_vrs_mode(Some("1"), true), 1);
        assert_eq!(parse_vrs_mode(Some("2"), true), 2);
    }
}
