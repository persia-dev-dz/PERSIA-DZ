//! Hybrid frame pacer, waitable swap-chain latency guard, per-frame GPU timestamp tracker,
//! and lightweight benchmark JSON telemetry snapshot (`LARP_BENCHMARK_JSON`).

use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering};
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};

use windows::Win32::Foundation::{CloseHandle, HANDLE};
use windows::Win32::Graphics::Direct3D12::*;
use windows::Win32::Graphics::Dxgi::*;
use windows::Win32::Media::{timeBeginPeriod, timeEndPeriod};
use windows::Win32::System::Threading::WaitForSingleObject;

/// Maximum WaitForSingleObject timeout for the waitable swap-chain handle (ms),
/// bounded so focus switches, device resets, or shutdown never deadlock.
const WAITABLE_TIMEOUT_MS: u32 = 34;

static WAITABLE_SWAPCHAIN: AtomicBool = AtomicBool::new(false);
static CONFIGURED_FPS: AtomicU32 = AtomicU32::new(0);
static LAST_GPU_US: AtomicU64 = AtomicU64::new(0);
static LAST_CPU_US: AtomicU64 = AtomicU64::new(0);
static VRAM_USED_BYTES: AtomicU64 = AtomicU64::new(0);
static VRAM_BUDGET_BYTES: AtomicU64 = AtomicU64::new(0);
static VRAM_SHARED_BYTES: AtomicU64 = AtomicU64::new(0);
static PEAK_VRAM_USED_BYTES: AtomicU64 = AtomicU64::new(0);
static PEAK_VRAM_SHARED_BYTES: AtomicU64 = AtomicU64::new(0);
static FPS_1PCT_LOW_X100: AtomicU64 = AtomicU64::new(0);
static GPU_FRAME_WINDOW_US: Mutex<Vec<u64>> = Mutex::new(Vec::new());
static LAST_JSON_WRITE: Mutex<Option<Instant>> = Mutex::new(None);
#[repr(align(64))]
struct CachePaddedU64(AtomicU64);

static CPU_STAGE_FRAME_US: [CachePaddedU64; 4] = [
    CachePaddedU64(AtomicU64::new(0)),
    CachePaddedU64(AtomicU64::new(0)),
    CachePaddedU64(AtomicU64::new(0)),
    CachePaddedU64(AtomicU64::new(0)),
];
static CPU_STAGE_WINDOWS_US: [Mutex<Vec<u64>>; 4] = [
    Mutex::new(Vec::new()),
    Mutex::new(Vec::new()),
    Mutex::new(Vec::new()),
    Mutex::new(Vec::new()),
];

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(usize)]
pub(crate) enum CpuStage {
    Record = 0,
    WatchCopy = 1,
    RtPrep = 2,
    SubmitPresent = 3,
}

#[inline]
pub(crate) fn cpu_profile_enabled() -> bool {
    static ENABLED: OnceLock<bool> = OnceLock::new();
    *ENABLED.get_or_init(|| {
        let env_on = std::env::var("LARP_CPU_PROFILE")
            .ok()
            .is_some_and(|v| matches!(v.trim(), "1" | "on" | "true" | "ON" | "TRUE"));
        env_on || benchmark_json_path().is_some()
    })
}

#[inline]
pub(crate) fn record_cpu_stage_us(stage: CpuStage, us: u64) {
    if !cpu_profile_enabled() || us == 0 {
        return;
    }
    CPU_STAGE_FRAME_US[stage as usize].0.fetch_add(us, Ordering::Relaxed);
}

pub(crate) fn finish_cpu_profile_frame() {
    if !cpu_profile_enabled() {
        return;
    }
    for i in 0..4 {
        let us = CPU_STAGE_FRAME_US[i].0.swap(0, Ordering::Relaxed);
        let mut win = CPU_STAGE_WINDOWS_US[i].lock().unwrap_or_else(|e| e.into_inner());
        if win.len() >= 256 {
            win.drain(..128);
        }
        win.push(us);
    }
}

pub(crate) fn median_and_p99_ms(samples: &[u64]) -> (f64, f64) {
    if samples.is_empty() {
        return (0.0, 0.0);
    }
    let mut sorted = samples.to_vec();
    sorted.sort_unstable();
    let med_idx = sorted.len() / 2;
    let p99_idx = ((sorted.len() - 1) * 99) / 100;
    (sorted[med_idx] as f64 / 1000.0, sorted[p99_idx] as f64 / 1000.0)
}

/// RAII guard for Windows 1 ms multimedia timer granularity during frame pacing sleeps.
pub(crate) struct TimerPeriodGuard(u32);

impl TimerPeriodGuard {
    /// Requests `period_ms` timer granularity (1 ms when pacing). Falls back silently if
    /// the OS declines.
    pub(crate) fn enter(period_ms: u32) -> Option<Self> {
        let period_ms = period_ms.max(1);
        // SAFETY: paired with `timeEndPeriod` on Drop with the same `period_ms`.
        let rc = unsafe { timeBeginPeriod(period_ms) };
        (rc == 0).then_some(Self(period_ms))
    }
}

impl Drop for TimerPeriodGuard {
    fn drop(&mut self) {
        // SAFETY: `self.0` was successfully acquired in `TimerPeriodGuard::enter`.
        unsafe {
            let _ = timeEndPeriod(self.0);
        }
    }
}

/// Evaluates whether waitable swap-chain latency=1 queuing should be enabled.
pub(crate) fn parse_waitable_flag(raw: Option<&str>, persia: bool, external_fg_swapchain: bool) -> bool {
    if external_fg_swapchain {
        return false;
    }
    match raw.map(str::trim) {
        Some("1" | "on" | "true" | "ON" | "TRUE") => true,
        Some("0" | "off" | "false" | "OFF" | "FALSE") => false,
        _ => persia,
    }
}

/// Process-wide policy for `DXGI_SWAP_CHAIN_FLAG_FRAME_LATENCY_WAITABLE_OBJECT`.
pub(crate) fn waitable_swapchain_enabled() -> bool {
    static RAW: OnceLock<Option<String>> = OnceLock::new();
    let raw = RAW.get_or_init(|| std::env::var("LARP_WAITABLE_SWAPCHAIN").ok());
    let external_fg = crate::xefg::on() || crate::streamline::active();
    parse_waitable_flag(raw.as_deref(), crate::profile::is_persia(), external_fg)
}

pub(crate) fn mark_swapchain_waitable(waitable: bool) {
    WAITABLE_SWAPCHAIN.store(waitable, Ordering::Release);
}

pub(crate) fn is_swapchain_waitable() -> bool {
    WAITABLE_SWAPCHAIN.load(Ordering::Acquire)
}

/// Converts optional FPS cap (`off` / `30` / `40` / `60`, etc.) to target frame duration.
pub(crate) fn target_frame_time(fps: Option<u32>) -> Option<Duration> {
    let fps = fps.filter(|&f| f > 0)?;
    let us = (1_000_000u64 + u64::from(fps) / 2) / u64::from(fps);
    Some(Duration::from_micros(us))
}

pub(crate) fn set_configured_fps(fps: Option<u32>) {
    CONFIGURED_FPS.store(fps.unwrap_or(0), Ordering::Relaxed);
}

pub(crate) fn record_gpu_frame_us(us: u64) {
    if us > 0 && us < 2_000_000 {
        LAST_GPU_US.store(us, Ordering::Relaxed);
        let mut win = GPU_FRAME_WINDOW_US.lock().unwrap_or_else(|e| e.into_inner());
        if win.len() >= 256 {
            win.drain(..128);
        }
        win.push(us);
    }
}

#[inline]
pub(crate) fn last_gpu_us() -> u64 {
    LAST_GPU_US.load(Ordering::Relaxed)
}

pub(crate) fn record_fps_1pct_low(fps: f64) {
    if fps.is_finite() && fps >= 0.0 {
        FPS_1PCT_LOW_X100.store((fps * 100.0).round() as u64, Ordering::Relaxed);
    }
}

pub(crate) fn record_cpu_frame_us(us: u64) {
    if us > 0 && us < 2_000_000 {
        LAST_CPU_US.store(us, Ordering::Relaxed);
    }
}

pub(crate) fn record_vram_bytes(used: u64, budget: u64, shared: u64) {
    VRAM_USED_BYTES.store(used, Ordering::Relaxed);
    VRAM_BUDGET_BYTES.store(budget, Ordering::Relaxed);
    VRAM_SHARED_BYTES.store(shared, Ordering::Relaxed);
    PEAK_VRAM_USED_BYTES.fetch_max(used, Ordering::Relaxed);
    PEAK_VRAM_SHARED_BYTES.fetch_max(shared, Ordering::Relaxed);
}

/// Live telemetry snapshot surfaced to the F9/F10 overlay and optional benchmark JSON.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct FrameTelemetrySnapshot {
    pub target_fps: u32,
    pub cpu_ms: f64,
    pub gpu_ms: f64,
    pub vram_used_mb: u64,
    pub vram_budget_mb: u64,
    pub shared_mb: u64,
    pub peak_resident_vram_mb: u64,
    pub peak_shared_mb: u64,
    pub gpu_frame_p99_ms: f64,
    pub fps_1pct_low: f64,
    pub cpu_record_ms_median: f64,
    pub cpu_record_ms_p99: f64,
    pub cpu_watch_copy_ms_median: f64,
    pub cpu_watch_copy_ms_p99: f64,
    pub cpu_rt_prep_ms_median: f64,
    pub cpu_rt_prep_ms_p99: f64,
    pub cpu_submit_present_ms_median: f64,
    pub cpu_submit_present_ms_p99: f64,
}

pub(crate) fn snapshot() -> FrameTelemetrySnapshot {
    let gpu_frame_p99_ms = {
        let win = GPU_FRAME_WINDOW_US.lock().unwrap_or_else(|e| e.into_inner());
        if win.is_empty() {
            0.0
        } else {
            let mut sorted = win.clone();
            sorted.sort_unstable();
            let idx = ((sorted.len() - 1) * 99) / 100;
            sorted[idx] as f64 / 1000.0
        }
    };
    let stage_stats = |idx: usize| -> (f64, f64) {
        if !cpu_profile_enabled() {
            return (0.0, 0.0);
        }
        let win = CPU_STAGE_WINDOWS_US[idx].lock().unwrap_or_else(|e| e.into_inner());
        median_and_p99_ms(&win)
    };
    let (cpu_record_ms_median, cpu_record_ms_p99) = stage_stats(CpuStage::Record as usize);
    let (cpu_watch_copy_ms_median, cpu_watch_copy_ms_p99) = stage_stats(CpuStage::WatchCopy as usize);
    let (cpu_rt_prep_ms_median, cpu_rt_prep_ms_p99) = stage_stats(CpuStage::RtPrep as usize);
    let (cpu_submit_present_ms_median, cpu_submit_present_ms_p99) = stage_stats(CpuStage::SubmitPresent as usize);
    FrameTelemetrySnapshot {
        target_fps: CONFIGURED_FPS.load(Ordering::Relaxed),
        cpu_ms: LAST_CPU_US.load(Ordering::Relaxed) as f64 / 1000.0,
        gpu_ms: LAST_GPU_US.load(Ordering::Relaxed) as f64 / 1000.0,
        vram_used_mb: VRAM_USED_BYTES.load(Ordering::Relaxed) >> 20,
        vram_budget_mb: VRAM_BUDGET_BYTES.load(Ordering::Relaxed) >> 20,
        shared_mb: VRAM_SHARED_BYTES.load(Ordering::Relaxed) >> 20,
        peak_resident_vram_mb: PEAK_VRAM_USED_BYTES.load(Ordering::Relaxed) >> 20,
        peak_shared_mb: PEAK_VRAM_SHARED_BYTES.load(Ordering::Relaxed) >> 20,
        gpu_frame_p99_ms,
        fps_1pct_low: FPS_1PCT_LOW_X100.load(Ordering::Relaxed) as f64 / 100.0,
        cpu_record_ms_median,
        cpu_record_ms_p99,
        cpu_watch_copy_ms_median,
        cpu_watch_copy_ms_p99,
        cpu_rt_prep_ms_median,
        cpu_rt_prep_ms_p99,
        cpu_submit_present_ms_median,
        cpu_submit_present_ms_p99,
    }
}

/// Owned waitable handle acquired from `IDXGISwapChain3::GetFrameLatencyWaitableObject`.
pub(crate) struct WaitableHandle(HANDLE);

// SAFETY: Win32 event/waitable synchronization handles are safe to send and share across threads.
unsafe impl Send for WaitableHandle {}
// SAFETY: same.
unsafe impl Sync for WaitableHandle {}

impl WaitableHandle {
    pub(crate) fn from_swapchain(swap_chain: &IDXGISwapChain3, max_latency: u32) -> Option<Self> {
        // SAFETY: valid flip-model waitable swap-chain.
        unsafe {
            swap_chain.SetMaximumFrameLatency(max_latency.max(1)).ok()?;
            let handle = swap_chain.GetFrameLatencyWaitableObject();
            if handle.is_invalid() || handle.0.is_null() {
                None
            } else {
                Some(Self(handle))
            }
        }
    }

    pub(crate) fn wait(&self, timeout_ms: u32) {
        // SAFETY: `self.0` is a valid waitable swap-chain handle owned until Drop.
        unsafe {
            let _ = WaitForSingleObject(self.0, timeout_ms.min(WAITABLE_TIMEOUT_MS));
        }
    }
}

impl Drop for WaitableHandle {
    fn drop(&mut self) {
        // SAFETY: `self.0` is valid and owned by this wrapper.
        unsafe {
            let _ = CloseHandle(self.0);
        }
    }
}

use windows::core::Interface;

const GPU_TIMER_SLOTS: usize = 4;

#[derive(Clone, Copy, PartialEq, Eq)]
enum TimerSlotState {
    Free,
    Started,
    InFlight,
}

struct GpuTimerSlot {
    allocator: ID3D12CommandAllocator,
    start_list: ID3D12GraphicsCommandList,
    start_cmd: Option<ID3D12CommandList>,
    fence: Option<(ID3D12Fence, u64)>,
    state: TimerSlotState,
}

/// 4-slot fence-tracked full-frame Graphics Queue GPU timestamp ring (`Start` before first
/// frame workload batch, `End` + `Resolve` at frame present, read back strictly after fence completion).
pub(crate) struct GpuFrameTimer {
    query_heap: ID3D12QueryHeap,
    readback_buffer: ID3D12Resource,
    frequency: u64,
    slots: Vec<GpuTimerSlot>,
    next_slot: usize,
    active_slot: Option<usize>,
}

// SAFETY: D3D12 interfaces are free-threaded.
unsafe impl Send for GpuFrameTimer {}
// SAFETY: same.
unsafe impl Sync for GpuFrameTimer {}

static GLOBAL_GPU_TIMER: Mutex<Option<GpuFrameTimer>> = Mutex::new(None);
static GPU_FRAME_OPEN: AtomicBool = AtomicBool::new(false);

impl GpuFrameTimer {
    pub(crate) fn new(device: &ID3D12Device, queue: &ID3D12CommandQueue) -> windows::core::Result<Self> {
        // SAFETY: live graphics queue.
        let frequency = unsafe { queue.GetTimestampFrequency()? };
        let heap_desc = D3D12_QUERY_HEAP_DESC {
            Type: D3D12_QUERY_HEAP_TYPE_TIMESTAMP,
            Count: (GPU_TIMER_SLOTS * 2) as u32,
            NodeMask: 0,
        };
        let mut query_heap: Option<ID3D12QueryHeap> = None;
        // SAFETY: valid device.
        unsafe { device.CreateQueryHeap(&heap_desc, &mut query_heap)? };
        let query_heap = query_heap.ok_or_else(|| windows::core::Error::from_hresult(windows::core::HRESULT(-1)))?;
        let readback_props = D3D12_HEAP_PROPERTIES {
            Type: D3D12_HEAP_TYPE_READBACK,
            ..Default::default()
        };
        let readback_desc = D3D12_RESOURCE_DESC {
            Dimension: D3D12_RESOURCE_DIMENSION_BUFFER,
            Width: (GPU_TIMER_SLOTS * 16) as u64,
            Height: 1,
            DepthOrArraySize: 1,
            MipLevels: 1,
            SampleDesc: windows::Win32::Graphics::Dxgi::Common::DXGI_SAMPLE_DESC { Count: 1, Quality: 0 },
            Layout: D3D12_TEXTURE_LAYOUT_ROW_MAJOR,
            ..Default::default()
        };
        let mut readback_buffer: Option<ID3D12Resource> = None;
        // SAFETY: plain 64-byte readback buffer for 4x2 timestamp qwords.
        unsafe {
            device.CreateCommittedResource(
                &readback_props,
                D3D12_HEAP_FLAG_NONE,
                &readback_desc,
                D3D12_RESOURCE_STATE_COPY_DEST,
                None,
                &mut readback_buffer,
            )?;
        }
        let readback_buffer = readback_buffer.ok_or_else(|| windows::core::Error::from_hresult(windows::core::HRESULT(-1)))?;
        let mut slots = Vec::with_capacity(GPU_TIMER_SLOTS);
        for slot in 0..GPU_TIMER_SLOTS {
            // SAFETY: valid device, creating dedicated start-timestamp command allocator and list per ring slot.
            let (allocator, start_list) = unsafe {
                let allocator: ID3D12CommandAllocator = device.CreateCommandAllocator(D3D12_COMMAND_LIST_TYPE_DIRECT)?;
                let start_list: ID3D12GraphicsCommandList =
                    device.CreateCommandList(0, D3D12_COMMAND_LIST_TYPE_DIRECT, &allocator, None)?;
                start_list.EndQuery(&query_heap, D3D12_QUERY_TYPE_TIMESTAMP, (slot * 2) as u32);
                start_list.Close()?;
                (allocator, start_list)
            };
            let start_cmd = start_list.cast::<ID3D12CommandList>().ok();
            slots.push(GpuTimerSlot {
                allocator,
                start_list,
                start_cmd,
                fence: None,
                state: TimerSlotState::Free,
            });
        }
        Ok(Self {
            query_heap,
            readback_buffer,
            frequency: frequency.max(1),
            slots,
            next_slot: 0,
            active_slot: None,
        })
    }

    fn poll_completed(&mut self) {
        for slot_idx in 0..self.slots.len() {
            if self.slots[slot_idx].state != TimerSlotState::InFlight {
                continue;
            }
            let done = self.slots[slot_idx]
                .fence
                .as_ref()
                .is_some_and(|(fence, val)| {
                    // SAFETY: live ID3D12Fence queried without blocking.
                    unsafe { fence.GetCompletedValue() >= *val }
                });
            if !done {
                continue;
            }
            if let Some(us) = self.read_slot_us(slot_idx) {
                record_gpu_frame_us(us);
            }
            if self.reset_slot(slot_idx) {
                self.slots[slot_idx].fence = None;
                self.slots[slot_idx].state = TimerSlotState::Free;
            }
        }
    }

    fn reset_slot(&self, slot_idx: usize) -> bool {
        let slot = &self.slots[slot_idx];
        // SAFETY: fence for this slot completed on GPU before resetting allocator/list.
        unsafe {
            if slot.allocator.Reset().is_err() {
                return false;
            }
            if slot.start_list.Reset(&slot.allocator, None).is_err() {
                return false;
            }
            slot.start_list
                .EndQuery(&self.query_heap, D3D12_QUERY_TYPE_TIMESTAMP, (slot_idx * 2) as u32);
            slot.start_list.Close().is_ok()
        }
    }

    fn read_slot_us(&self, slot_idx: usize) -> Option<u64> {
        let begin = slot_idx * 16;
        let end_off = begin + 16;
        // SAFETY: readback buffer region [begin..end_off) is retired behind completed fence.
        unsafe {
            let mut ptr: *mut std::ffi::c_void = std::ptr::null_mut();
            let range = D3D12_RANGE { Begin: begin, End: end_off };
            self.readback_buffer.Map(0, Some(&range), Some(&mut ptr)).ok()?;
            let qwords = std::slice::from_raw_parts(ptr.cast::<u8>().add(begin).cast::<u64>(), 2);
            let start = qwords[0];
            let end = qwords[1];
            let empty = D3D12_RANGE { Begin: 0, End: 0 };
            self.readback_buffer.Unmap(0, Some(&empty));
            (end > start).then(|| {
                ((u128::from(end - start) * 1_000_000) / u128::from(self.frequency)) as u64
            })
        }
    }

    fn begin_batch(&mut self) -> Option<ID3D12CommandList> {
        self.poll_completed();
        if self.active_slot.is_some() {
            GPU_FRAME_OPEN.store(true, Ordering::Release);
            return None;
        }
        for step in 0..GPU_TIMER_SLOTS {
            let idx = (self.next_slot + step) % GPU_TIMER_SLOTS;
            if self.slots[idx].state == TimerSlotState::Free
                && let Some(cmd) = self.slots[idx].start_cmd.clone()
            {
                self.slots[idx].state = TimerSlotState::Started;
                self.next_slot = (idx + 1) % GPU_TIMER_SLOTS;
                self.active_slot = Some(idx);
                GPU_FRAME_OPEN.store(true, Ordering::Release);
                return Some(cmd);
            }
        }
        None
    }

    /// Fallback for pure-menu frames where no 3D title graphics batch ran before Present.
    pub(crate) fn record_start(&mut self, cmd_list: &ID3D12GraphicsCommandList) {
        self.poll_completed();
        if self.active_slot.is_some() {
            return;
        }
        for step in 0..GPU_TIMER_SLOTS {
            let idx = (self.next_slot + step) % GPU_TIMER_SLOTS;
            if self.slots[idx].state == TimerSlotState::Free {
                // SAFETY: open graphics command list with live query heap.
                unsafe {
                    cmd_list.EndQuery(&self.query_heap, D3D12_QUERY_TYPE_TIMESTAMP, (idx * 2) as u32);
                }
                self.slots[idx].state = TimerSlotState::Started;
                self.next_slot = (idx + 1) % GPU_TIMER_SLOTS;
                self.active_slot = Some(idx);
                GPU_FRAME_OPEN.store(true, Ordering::Release);
                return;
            }
        }
    }

    pub(crate) fn record_end(&mut self, cmd_list: &ID3D12GraphicsCommandList) -> Option<usize> {
        let slot_idx = self.active_slot?;
        // SAFETY: open graphics command list; resolves start+end timestamps into slot's 16-byte slice.
        unsafe {
            cmd_list.EndQuery(&self.query_heap, D3D12_QUERY_TYPE_TIMESTAMP, (slot_idx * 2 + 1) as u32);
            cmd_list.ResolveQueryData(
                &self.query_heap,
                D3D12_QUERY_TYPE_TIMESTAMP,
                (slot_idx * 2) as u32,
                2,
                &self.readback_buffer,
                (slot_idx * 16) as u64,
            );
        }
        Some(slot_idx)
    }

    fn mark_submitted(&mut self, slot_idx: usize, fence: &ID3D12Fence, value: u64) {
        if self.active_slot == Some(slot_idx) {
            self.active_slot = None;
            GPU_FRAME_OPEN.store(false, Ordering::Release);
        }
        self.slots[slot_idx].fence = Some((fence.clone(), value));
        self.slots[slot_idx].state = TimerSlotState::InFlight;
    }

    fn abandon_active(&mut self, slot_idx: usize) {
        if self.active_slot == Some(slot_idx) {
            self.active_slot = None;
            GPU_FRAME_OPEN.store(false, Ordering::Release);
        }
        self.slots[slot_idx].fence = None;
        self.slots[slot_idx].state = TimerSlotState::Free;
    }
}

pub(crate) fn init_global_gpu_timer(device: &ID3D12Device, queue: &ID3D12CommandQueue) {
    let mut guard = GLOBAL_GPU_TIMER.lock().unwrap_or_else(|e| e.into_inner());
    if guard.is_some() {
        return;
    }
    if let Ok(timer) = GpuFrameTimer::new(device, queue) {
        *guard = Some(timer);
    }
}

pub(crate) fn poll_completed_gpu_frames() {
    if let Ok(mut guard) = GLOBAL_GPU_TIMER.try_lock()
        && let Some(timer) = guard.as_mut()
    {
        timer.poll_completed();
    }
}

/// Returns the frame-start timestamp command list on the first non-present Graphics queue
/// submission of a frame (`None` if already started this frame).
pub(crate) fn take_graphics_frame_start_list() -> Option<ID3D12CommandList> {
    if GPU_FRAME_OPEN.load(Ordering::Acquire) {
        return None;
    }
    let mut guard = GLOBAL_GPU_TIMER.lock().unwrap_or_else(|e| e.into_inner());
    guard.as_mut()?.begin_batch()
}

/// Records the start timestamp on `cmd_list` only if no prior Graphics workload started this frame.
pub(crate) fn ensure_graphics_frame_started(cmd_list: &ID3D12GraphicsCommandList) {
    if GPU_FRAME_OPEN.load(Ordering::Acquire) {
        return;
    }
    let mut guard = GLOBAL_GPU_TIMER.lock().unwrap_or_else(|e| e.into_inner());
    if let Some(timer) = guard.as_mut() {
        timer.record_start(cmd_list);
    }
}

/// Ends and resolves the current Graphics frame timestamp span on an open present/side command list.
pub(crate) fn record_graphics_frame_end(cmd_list: &ID3D12GraphicsCommandList) -> Option<usize> {
    let mut guard = GLOBAL_GPU_TIMER.lock().unwrap_or_else(|e| e.into_inner());
    guard.as_mut()?.record_end(cmd_list)
}

/// `dlssfg::Presenting::run` shares one command-list helper between Streamline HUDless
/// copies (before `Host::present`) and native/FSR/XeSS side presents. Only the final `Kept`
/// side present should close the full-frame GPU timer; HUDless copies and intermediate
/// generated frames leave `Host::present` (or `Kept`) to end the timer.
pub(crate) const fn should_end_dlssfg_side_timer(
    is_kept_frame: bool,
    is_streamline_hudless_copy: bool,
) -> bool {
    !is_streamline_hudless_copy && is_kept_frame
}

/// Associates a resolved timestamp slot with the fence signal immediately following its submission.
pub(crate) fn finish_graphics_frame_submit(slot_idx: Option<usize>, fence: &ID3D12Fence, value: u64) {
    let Some(slot_idx) = slot_idx else { return };
    let mut guard = GLOBAL_GPU_TIMER.lock().unwrap_or_else(|e| e.into_inner());
    if let Some(timer) = guard.as_mut() {
        if value > 0 {
            timer.mark_submitted(slot_idx, fence, value);
        } else {
            timer.abandon_active(slot_idx);
        }
    }
}

fn benchmark_json_path() -> Option<&'static std::path::PathBuf> {
    static PATH: OnceLock<Option<std::path::PathBuf>> = OnceLock::new();
    PATH.get_or_init(|| {
        std::env::var_os("LARP_BENCHMARK_JSON")
            .filter(|v| !v.is_empty())
            .map(std::path::PathBuf::from)
    })
    .as_ref()
}

pub(crate) fn format_benchmark_json(s: &FrameTelemetrySnapshot) -> String {
    format!(
        "{{\n  \"target_fps\": {},\n  \"cpu_ms\": {:.3},\n  \"gpu_ms\": {:.3},\n  \"vram_used_mb\": {},\n  \"vram_budget_mb\": {},\n  \"shared_mb\": {},\n  \"peak_resident_vram_mb\": {},\n  \"peak_shared_mb\": {},\n  \"gpu_frame_p99_ms\": {:.3},\n  \"fps_1pct_low\": {:.2},\n  \"cpu_record_ms_median\": {:.3},\n  \"cpu_record_ms_p99\": {:.3},\n  \"cpu_watch_copy_ms_median\": {:.3},\n  \"cpu_watch_copy_ms_p99\": {:.3},\n  \"cpu_rt_prep_ms_median\": {:.3},\n  \"cpu_rt_prep_ms_p99\": {:.3},\n  \"cpu_submit_present_ms_median\": {:.3},\n  \"cpu_submit_present_ms_p99\": {:.3}\n}}\n",
        s.target_fps,
        s.cpu_ms,
        s.gpu_ms,
        s.vram_used_mb,
        s.vram_budget_mb,
        s.shared_mb,
        s.peak_resident_vram_mb,
        s.peak_shared_mb,
        s.gpu_frame_p99_ms,
        s.fps_1pct_low,
        s.cpu_record_ms_median,
        s.cpu_record_ms_p99,
        s.cpu_watch_copy_ms_median,
        s.cpu_watch_copy_ms_p99,
        s.cpu_rt_prep_ms_median,
        s.cpu_rt_prep_ms_p99,
        s.cpu_submit_present_ms_median,
        s.cpu_submit_present_ms_p99
    )
}

/// Writes an atomic telemetry JSON snapshot at most once per second when `LARP_BENCHMARK_JSON` is set.
pub(crate) fn maybe_write_benchmark_json() {
    let Some(path) = benchmark_json_path() else {
        return;
    };
    {
        let mut last = LAST_JSON_WRITE.lock().unwrap_or_else(|e| e.into_inner());
        let now = Instant::now();
        if last.is_some_and(|t| now.duration_since(t) < Duration::from_secs(1)) {
            return;
        }
        *last = Some(now);
    }
    let json = format_benchmark_json(&snapshot());
    if let Some(parent) = path.parent() && !parent.as_os_str().is_empty() {
        let _ = std::fs::create_dir_all(parent);
    }
    let tmp = path.with_extension("json.tmp");
    if std::fs::write(&tmp, json.as_bytes()).is_ok() {
        let _ = std::fs::rename(&tmp, path);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn waitable_flag_honors_fg_and_persia_defaults() {
        assert!(!parse_waitable_flag(None, false, false));
        assert!(parse_waitable_flag(None, true, false));
        assert!(!parse_waitable_flag(Some("0"), true, false));
        assert!(parse_waitable_flag(Some("1"), false, false));
        // Streamline or XeSS-FG owns its own swap-chain pacing: always disabled.
        assert!(!parse_waitable_flag(Some("1"), true, true));
    }

    #[test]
    fn target_frame_time_supports_off_30_40_60() {
        assert_eq!(target_frame_time(None), None);
        assert_eq!(target_frame_time(Some(0)), None);
        assert_eq!(target_frame_time(Some(30)), Some(Duration::from_micros(33_333)));
        assert_eq!(target_frame_time(Some(40)), Some(Duration::from_micros(25_000)));
        assert_eq!(target_frame_time(Some(60)), Some(Duration::from_micros(16_667)));
    }

    #[test]
    fn benchmark_json_formats_cleanly() {
        let snap = FrameTelemetrySnapshot {
            target_fps: 30,
            cpu_ms: 8.45,
            gpu_ms: 28.125,
            vram_used_mb: 4410,
            vram_budget_mb: 5234,
            shared_mb: 120,
            peak_resident_vram_mb: 4480,
            peak_shared_mb: 128,
            gpu_frame_p99_ms: 33.1,
            fps_1pct_low: 24.5,
            cpu_record_ms_median: 4.1,
            cpu_record_ms_p99: 6.8,
            cpu_watch_copy_ms_median: 1.2,
            cpu_watch_copy_ms_p99: 2.5,
            cpu_rt_prep_ms_median: 0.9,
            cpu_rt_prep_ms_p99: 1.7,
            cpu_submit_present_ms_median: 2.3,
            cpu_submit_present_ms_p99: 4.4,
        };
        let out = format_benchmark_json(&snap);
        assert!(out.contains("\"target_fps\": 30"));
        assert!(out.contains("\"cpu_ms\": 8.450"));
        assert!(out.contains("\"gpu_ms\": 28.125"));
        assert!(out.contains("\"vram_used_mb\": 4410"));
        assert!(out.contains("\"vram_budget_mb\": 5234"));
        assert!(out.contains("\"peak_resident_vram_mb\": 4480"));
        assert!(out.contains("\"cpu_record_ms_median\": 4.100"));
        assert!(out.contains("\"cpu_submit_present_ms_p99\": 4.400"));
    }

    #[test]
    fn cpu_stage_median_and_p99_compute_correctly() {
        assert_eq!(median_and_p99_ms(&[]), (0.0, 0.0));
        let samples = [1_000, 2_000, 3_000, 4_000, 10_000];
        let (med, p99) = median_and_p99_ms(&samples);
        assert!((med - 3.0).abs() < 1e-6);
        assert!((p99 - 4.0).abs() < 1e-6 || (p99 - 10.0).abs() < 1e-6);
    }

    #[test]
    fn timer_period_guard_enters_and_drops_cleanly() {
        let _guard = TimerPeriodGuard::enter(1);
    }

    #[test]
    fn dlssfg_side_timer_only_ends_on_non_streamline_kept_present() {
        assert!(!should_end_dlssfg_side_timer(true, true));
        assert!(!should_end_dlssfg_side_timer(false, true));
        assert!(!should_end_dlssfg_side_timer(false, false));
        assert!(should_end_dlssfg_side_timer(true, false));
    }
}
