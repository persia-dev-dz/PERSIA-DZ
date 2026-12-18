//! Closed-loop Dynamic Resolution Scaling (DRS) driven by real GPU frame time (`G:` ms).
//!
//! Adjusts the upscaler's internal render scale smoothly between `0.50` (`960x544`)
//! and the user's requested scale (capped at `0.67` / `1280x720`) using an EMA
//! of completed Graphics Queue GPU frame times, hysteresis streaks, and a
//! minimum 15-frame cooldown to prevent resolution oscillation.

use std::sync::atomic::{AtomicU32, Ordering};
use std::sync::{Mutex, OnceLock};

pub(crate) const MIN_SCALE: f32 = 0.50;
pub(crate) const MAX_CEILING_SCALE: f32 = 0.67;
const EMA_ALPHA: f64 = 0.20; // ~9-10 frame EMA
const STEP_DOWN: f32 = 0.03;
const STEP_UP: f32 = 0.02;
const HIGH_MS: f64 = 31.0;
const LOW_MS: f64 = 25.5;
const HIGH_STREAK_REQ: u32 = 6;
const LOW_STREAK_REQ: u32 = 24;
const COOLDOWN_FRAMES: u32 = 15;

#[derive(Debug, Clone)]
pub(crate) struct DrsController {
    scale: f32,
    ema_ms: Option<f64>,
    high_streak: u32,
    low_streak: u32,
    cooldown: u32,
}

impl DrsController {
    pub(crate) const fn new() -> Self {
        Self {
            scale: MAX_CEILING_SCALE,
            ema_ms: None,
            high_streak: 0,
            low_streak: 0,
            cooldown: 0,
        }
    }

    pub(crate) fn step(&mut self, gpu_us: u64, base_scale: f32) -> f32 {
        let ceiling = base_scale.clamp(MIN_SCALE, MAX_CEILING_SCALE);
        self.scale = self.scale.clamp(MIN_SCALE, ceiling);

        if gpu_us == 0 || gpu_us >= 2_000_000 {
            return self.scale;
        }
        let sample_ms = gpu_us as f64 / 1000.0;
        let ema = match self.ema_ms {
            Some(prev) => prev * (1.0 - EMA_ALPHA) + sample_ms * EMA_ALPHA,
            None => sample_ms,
        };
        self.ema_ms = Some(ema);

        if ema > HIGH_MS {
            self.high_streak = self.high_streak.saturating_add(1);
            self.low_streak = 0;
        } else if ema < LOW_MS {
            self.low_streak = self.low_streak.saturating_add(1);
            self.high_streak = 0;
        } else {
            self.high_streak = 0;
            self.low_streak = 0;
        }

        if self.cooldown > 0 {
            self.cooldown -= 1;
            return self.scale;
        }

        if self.high_streak >= HIGH_STREAK_REQ && self.scale > MIN_SCALE {
            self.scale = (self.scale - STEP_DOWN).max(MIN_SCALE);
            self.high_streak = 0;
            self.cooldown = COOLDOWN_FRAMES;
        } else if self.low_streak >= LOW_STREAK_REQ && self.scale < ceiling {
            self.scale = (self.scale + STEP_UP).min(ceiling);
            self.low_streak = 0;
            self.cooldown = COOLDOWN_FRAMES;
        }

        self.scale
    }
}

static DRS_STATE: Mutex<DrsController> = Mutex::new(DrsController::new());
static DRS_SCALE_BITS: AtomicU32 = AtomicU32::new(0x3F2B_851F); // 0.67f32

pub(crate) fn parse_persia_drs(raw: Option<&str>, persia_active: bool) -> bool {
    match raw.map(str::trim) {
        Some("0" | "off" | "false" | "OFF" | "FALSE") => false,
        Some("1" | "on" | "true" | "ON" | "TRUE") => true,
        _ => persia_active,
    }
}

pub(crate) fn enabled() -> bool {
    static RAW: OnceLock<Option<String>> = OnceLock::new();
    let raw = RAW.get_or_init(|| std::env::var("LARP_PERSIA_DRS").ok());
    parse_persia_drs(raw.as_deref(), crate::profile::is_persia())
}

pub(crate) fn clamped_scale(base_scale: f32) -> f32 {
    let ceiling = base_scale.clamp(MIN_SCALE, MAX_CEILING_SCALE);
    let drs = f32::from_bits(DRS_SCALE_BITS.load(Ordering::Relaxed));
    drs.clamp(MIN_SCALE, ceiling)
}

pub(crate) fn step(gpu_us: u64, base_scale: f32) {
    if !enabled() {
        return;
    }
    if let Ok(mut ctrl) = DRS_STATE.try_lock() {
        let next = ctrl.step(gpu_us, base_scale);
        DRS_SCALE_BITS.store(next.to_bits(), Ordering::Relaxed);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn drs_env_defaults_on_for_persia_and_allows_opt_out() {
        assert!(!parse_persia_drs(None, false));
        assert!(parse_persia_drs(None, true));
        assert!(!parse_persia_drs(Some("0"), true));
        assert!(parse_persia_drs(Some("1"), false));
    }

    #[test]
    fn drs_ema_step_down_hysteresis_and_cooldown() {
        let mut ctrl = DrsController::new();
        let base = 0.58_f32;
        // First 5 high frames (34 ms): should not step down before 6 consecutive high EMA frames.
        for _ in 0..5 {
            assert_eq!(ctrl.step(34_000, base), base);
        }
        // 6th high frame triggers -3% step down and 15-frame cooldown.
        let s1 = ctrl.step(34_000, base);
        assert!((s1 - 0.55).abs() < 1e-5, "expected 0.55, got {s1}");

        // During 15-frame cooldown, scale must remain locked even with high GPU time.
        for _ in 0..15 {
            assert_eq!(ctrl.step(35_000, base), s1);
        }
        // After cooldown + 6 high frames, steps down again toward 0.50 floor.
        let mut s2 = s1;
        for _ in 0..6 {
            s2 = ctrl.step(35_000, base);
        }
        assert!(s2 < s1 && s2 >= MIN_SCALE);
    }

    #[test]
    fn drs_step_up_requires_24_low_frames_and_clamps_to_ceiling() {
        let mut ctrl = DrsController::new();
        let base = 0.58_f32;
        // Force down once.
        for _ in 0..6 {
            ctrl.step(35_000, base);
        }
        assert!((ctrl.scale - 0.55).abs() < 1e-5);
        // Clear cooldown with neutral 28 ms frames.
        for _ in 0..15 {
            ctrl.step(28_000, base);
        }
        // Feed 23 frames at 20 ms — EMA drops below 25.5, but streak < 24 so no step up yet.
        // First a few frames pull EMA down below 25.5; verify it never steps up before 24 low-EMA frames.
        let mut stepped_early = false;
        for i in 0..23 {
            let s = ctrl.step(20_000, base);
            if i < 20 && s > 0.55 {
                stepped_early = true;
            }
        }
        assert!(!stepped_early);
        // Eventually reaches ceiling `base` (0.58) and never exceeds it.
        for _ in 0..40 {
            let s = ctrl.step(18_000, base);
            assert!(s <= base + 1e-6);
        }
        assert!((ctrl.scale - base).abs() < 1e-5);
    }
}
