//! Event-driven DXGI VRAM budget monitor (`RegisterVideoMemoryBudgetChangeNotificationEvent`),
//! priority residency grouping, and placed-resource transient heap aliasing (`windows 0.62`).

use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Mutex, OnceLock};

use windows::Win32::Foundation::{CloseHandle, HANDLE, WAIT_OBJECT_0};
use windows::Win32::Graphics::Direct3D12::*;
use windows::Win32::Graphics::Dxgi::*;
use windows::Win32::System::Threading::{CreateEventW, WaitForSingleObject};

/// Proactive eviction trigger ratio against the OS DXGI local budget (88%).
pub(crate) const EVICTION_THRESHOLD: f64 = 0.88;
pub(crate) const NON_LOCAL_TRIM_THRESHOLD_BYTES: u64 = 192 << 20;
pub(crate) const LOCAL_TRIM_PCT: u64 = 85;

/// Pure threshold helper (`shared_used > 192 MiB` OR `local_used > 85%` of `local_budget`).
pub(crate) fn should_trim_non_local_bytes(shared_used: u64, local_used: u64, local_budget: u64) -> bool {
    shared_used > NON_LOCAL_TRIM_THRESHOLD_BYTES
        || (local_budget > 0 && local_used.saturating_mul(100) > local_budget.saturating_mul(LOCAL_TRIM_PCT))
}

/// Triggers bounded idle-heap trimming on `PERSIA_6GB_16GB` when shared spill exceeds
/// 192 MiB or local VRAM exceeds 85% of budget (rate-limited to at most once every 30 frames).
pub(crate) fn maybe_trim_on_pressure(shared_used: u64, local_used: u64, local_budget: u64) {
    static LAST_TRIM_FRAME: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
    if !crate::profile::is_persia() || !should_trim_non_local_bytes(shared_used, local_used, local_budget) {
        return;
    }
    let frame = crate::frame::current();
    let prev = LAST_TRIM_FRAME.load(Ordering::Relaxed);
    if frame.saturating_sub(prev) >= 30
        && LAST_TRIM_FRAME
            .compare_exchange(prev, frame, Ordering::Relaxed, Ordering::Relaxed)
            .is_ok()
    {
        crate::heaps::trim_idle_card_spare();
        crate::resource::retire_cold_placed_textures(600);
    }
}

/// Tracks DXGI local VRAM usage/budget and receives OS budget-contraction notifications.
pub struct VramBudgetMonitor {
    adapter: IDXGIAdapter3,
    notify_event: HANDLE,
    notify_cookie: u32,
}

// SAFETY: DXGI adapter COM pointer and Win32 Event HANDLE are safe across threads.
unsafe impl Send for VramBudgetMonitor {}
// SAFETY: same.
unsafe impl Sync for VramBudgetMonitor {}

impl VramBudgetMonitor {
    pub fn new(adapter: &IDXGIAdapter3) -> windows::core::Result<Self> {
        // SAFETY: creating an unnamed auto-reset Win32 event and registering it with DXGI.
        let notify_event = unsafe { CreateEventW(None, false, false, None)? };
        // SAFETY: `notify_event` is valid.
        let notify_cookie = unsafe { adapter.RegisterVideoMemoryBudgetChangeNotificationEvent(notify_event)? };
        Ok(Self {
            adapter: adapter.clone(),
            notify_event,
            notify_cookie,
        })
    }

    /// Queries the current DXGI `LOCAL` memory segment usage and OS budget.
    pub fn current_usage(&self) -> windows::core::Result<DXGI_QUERY_VIDEO_MEMORY_INFO> {
        let mut info = DXGI_QUERY_VIDEO_MEMORY_INFO::default();
        // SAFETY: valid adapter and output struct.
        unsafe {
            self.adapter
                .QueryVideoMemoryInfo(0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, &mut info)?;
        }
        Ok(info)
    }

    /// Returns `true` when local usage exceeds `EVICTION_THRESHOLD` (88%) of the OS budget.
    pub fn should_evict(&self) -> windows::core::Result<bool> {
        let info = self.current_usage()?;
        Ok(should_evict_bytes(info.CurrentUsage, info.Budget))
    }

    /// Non-blocking or timed poll on the DXGI budget-change notification event.
    pub fn wait_for_budget_change(&self, timeout_ms: u32) -> bool {
        // SAFETY: valid Win32 event handle owned until Drop.
        unsafe { WaitForSingleObject(self.notify_event, timeout_ms) == WAIT_OBJECT_0 }
    }
}

impl Drop for VramBudgetMonitor {
    fn drop(&mut self) {
        // SAFETY: `notify_cookie` and `notify_event` were created together in `new`.
        unsafe {
            let _ = self
                .adapter
                .UnregisterVideoMemoryBudgetChangeNotification(self.notify_cookie);
            let _ = CloseHandle(self.notify_event);
        }
    }
}

/// Pure threshold helper (`used / budget > 0.88`) safe against zero budget.
pub(crate) fn should_evict_bytes(used: u64, budget: u64) -> bool {
    budget > 0 && (used as f64) > (budget as f64) * EVICTION_THRESHOLD
}

static MONITOR: OnceLock<Mutex<VramBudgetMonitor>> = OnceLock::new();
static BUDGET_ALERT: AtomicBool = AtomicBool::new(false);

/// Registers the DXGI budget-change notification cleanly without panicking on older drivers.
pub(crate) fn try_init_monitor(adapter: &IDXGIAdapter3) {
    if MONITOR.get().is_some() {
        return;
    }
    match VramBudgetMonitor::new(adapter) {
        Ok(m) => {
            if MONITOR.set(Mutex::new(m)).is_ok() {
                tracing::debug!("vram_budget: DXGI budget-change notification event registered");
            }
        }
        Err(error) => {
            tracing::debug!(%error, "vram_budget: DXGI budget notification unavailable on this adapter");
        }
    }
}

/// Checks non-blockingly whether the OS lowered/updated the DXGI budget or usage crossed 88%.
pub(crate) fn check_pressure_event() -> bool {
    let Some(lock) = MONITOR.get() else {
        return false;
    };
    let Ok(m) = lock.try_lock() else {
        return BUDGET_ALERT.load(Ordering::Relaxed);
    };
    let changed = m.wait_for_budget_change(0);
    let over = m.should_evict().unwrap_or(false);
    let active = changed || over;
    BUDGET_ALERT.store(active, Ordering::Relaxed);
    active
}

/// Explicit residency priority cohorts (`HIGH` for FG/G-buffer/upscaler history,
/// `NORMAL` for shadow atlas/BVH, `LOW` for transient/scratch).
#[derive(Default)]
pub struct ResidencyGroups {
    pub high: Vec<ID3D12Pageable>,
    pub normal: Vec<ID3D12Pageable>,
    pub low: Vec<ID3D12Pageable>,
}

impl ResidencyGroups {
    pub fn apply(&self, device: &ID3D12Device1) -> windows::core::Result<()> {
        let apply_tier = |objs: &[ID3D12Pageable], prio: D3D12_RESIDENCY_PRIORITY| -> windows::core::Result<()> {
            if objs.is_empty() {
                return Ok(());
            }
            let raw: Vec<Option<ID3D12Pageable>> = objs.iter().cloned().map(Some).collect();
            let prios = vec![prio; objs.len()];
            // SAFETY: parallel slices of valid `Option<ID3D12Pageable>` and priorities.
            unsafe { device.SetResidencyPriority(objs.len() as u32, raw.as_ptr(), prios.as_ptr()) }
        };
        apply_tier(&self.high, D3D12_RESIDENCY_PRIORITY_HIGH)?;
        apply_tier(&self.normal, D3D12_RESIDENCY_PRIORITY_NORMAL)?;
        apply_tier(&self.low, D3D12_RESIDENCY_PRIORITY_LOW)?;
        Ok(())
    }
}

/// Shared placed-resource heap for two non-overlapping transient render targets (e.g.
/// volumetric scratch and bloom mip chain), ordered by `D3D12_RESOURCE_BARRIER_TYPE_ALIASING`.
pub struct AliasedTransientPair {
    pub heap: ID3D12Heap,
    pub volumetric_scratch: ID3D12Resource,
    pub bloom_chain: ID3D12Resource,
}

impl AliasedTransientPair {
    pub fn new(
        device: &ID3D12Device,
        shared_size_bytes: u64,
        volumetric_desc: &D3D12_RESOURCE_DESC,
        bloom_desc: &D3D12_RESOURCE_DESC,
    ) -> windows::core::Result<Self> {
        let heap_desc = D3D12_HEAP_DESC {
            SizeInBytes: shared_size_bytes,
            Properties: D3D12_HEAP_PROPERTIES {
                Type: D3D12_HEAP_TYPE_DEFAULT,
                ..Default::default()
            },
            Alignment: D3D12_DEFAULT_RESOURCE_PLACEMENT_ALIGNMENT as u64,
            Flags: D3D12_HEAP_FLAG_ALLOW_ONLY_RT_DS_TEXTURES,
        };
        let mut heap: Option<ID3D12Heap> = None;
        // SAFETY: valid device and heap description.
        unsafe { device.CreateHeap(&heap_desc, &mut heap)? };
        let heap = heap.ok_or_else(|| windows::core::Error::from_hresult(windows::core::HRESULT(-1)))?;

        let mut volumetric_scratch: Option<ID3D12Resource> = None;
        // SAFETY: placed resource within `heap` at offset 0.
        unsafe {
            device.CreatePlacedResource(
                &heap,
                0,
                volumetric_desc,
                D3D12_RESOURCE_STATE_COMMON,
                None,
                &mut volumetric_scratch,
            )?;
        }
        let mut bloom_chain: Option<ID3D12Resource> = None;
        // SAFETY: intentionally aliased at offset 0 inside the same heap.
        unsafe {
            device.CreatePlacedResource(
                &heap,
                0,
                bloom_desc,
                D3D12_RESOURCE_STATE_COMMON,
                None,
                &mut bloom_chain,
            )?;
        }
        Ok(Self {
            heap,
            volumetric_scratch: volumetric_scratch.ok_or_else(|| windows::core::Error::from_hresult(windows::core::HRESULT(-1)))?,
            bloom_chain: bloom_chain.ok_or_else(|| windows::core::Error::from_hresult(windows::core::HRESULT(-1)))?,
        })
    }

    pub fn transition_to_bloom(&self, cmd_list: &ID3D12GraphicsCommandList) {
        let barrier = D3D12_RESOURCE_BARRIER {
            Type: D3D12_RESOURCE_BARRIER_TYPE_ALIASING,
            Flags: D3D12_RESOURCE_BARRIER_FLAG_NONE,
            Anonymous: D3D12_RESOURCE_BARRIER_0 {
                Aliasing: std::mem::ManuallyDrop::new(D3D12_RESOURCE_ALIASING_BARRIER {
                    // SAFETY: borrowed pointers kept alive by `self.volumetric_scratch` and `self.bloom_chain`.
                    pResourceBefore: unsafe { std::mem::transmute_copy(&self.volumetric_scratch) },
                    pResourceAfter: unsafe { std::mem::transmute_copy(&self.bloom_chain) },
                }),
            },
        };
        // SAFETY: both placed resources live on `self.heap` and `cmd_list` is open.
        unsafe { cmd_list.ResourceBarrier(&[barrier]) };
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn eviction_threshold_triggers_above_88_percent() {
        let budget = 5234u64 << 20;
        let below = ((budget as f64) * 0.87) as u64;
        let above = ((budget as f64) * 0.89) as u64;
        assert!(!should_evict_bytes(below, budget));
        assert!(should_evict_bytes(above, budget));
        assert!(!should_evict_bytes(100, 0));
    }

    #[test]
    fn non_local_trim_triggers_above_192mib_shared_or_85pct_local() {
        let budget = 5234u64 << 20;
        let local_80 = (budget * 80) / 100;
        let local_86 = (budget * 86) / 100;
        assert!(!should_trim_non_local_bytes(128 << 20, local_80, budget));
        assert!(should_trim_non_local_bytes(193 << 20, local_80, budget));
        assert!(should_trim_non_local_bytes(64 << 20, local_86, budget));
    }
}
