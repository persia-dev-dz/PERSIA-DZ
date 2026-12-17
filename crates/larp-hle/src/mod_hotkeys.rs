//! Mod vs port hotkey isolation (`Alt + <key>` gate for precompiled ASI/DLL mods).
//!
//! When runtime mods (such as `ViceHook.dll` / `Kerosene.asi`) are loaded, their Win32
//! keyboard/raw-input queries and subclassed window procedures are wrapped via IAT
//! redirection so mod menu toggle (`Alt+F7`) and navigation (`Alt+Up/Down/Left/Right/
//! Enter/Backspace/-`) only trigger while `Alt` is held, `Alt+F4`/`Alt+Tab`/`Alt+Esc`
//! always remain reserved for Windows OS, and port/game hotkeys (`F5..F10`) ignore
//! `Alt`-modified chords.

use std::path::Path;
use std::sync::atomic::{AtomicBool, Ordering};

pub const VK_BACK: u16 = 0x08;
pub const VK_TAB: u16 = 0x09;
pub const VK_RETURN: u16 = 0x0D;
pub const VK_MENU: u16 = 0x12;
pub const VK_ESCAPE: u16 = 0x1B;
pub const VK_SPACE: u16 = 0x20;
pub const VK_PRIOR: u16 = 0x21;
pub const VK_NEXT: u16 = 0x22;
pub const VK_END: u16 = 0x23;
pub const VK_HOME: u16 = 0x24;
pub const VK_LEFT: u16 = 0x25;
pub const VK_UP: u16 = 0x26;
pub const VK_RIGHT: u16 = 0x27;
pub const VK_DOWN: u16 = 0x28;
pub const VK_SNAPSHOT: u16 = 0x2C;
pub const VK_INSERT: u16 = 0x2D;
pub const VK_DELETE: u16 = 0x2E;
pub const VK_X: u16 = b'X' as u16;
pub const VK_Z: u16 = b'Z' as u16;
pub const VK_MULTIPLY: u16 = 0x6A;
pub const VK_ADD: u16 = 0x6B;
pub const VK_SUBTRACT: u16 = 0x6D;
pub const VK_F1: u16 = 0x70;
pub const VK_F2: u16 = 0x71;
pub const VK_F3: u16 = 0x72;
pub const VK_F4: u16 = 0x73;
pub const VK_F5: u16 = 0x74;
pub const VK_F6: u16 = 0x75;
pub const VK_F7: u16 = 0x76;
pub const VK_F8: u16 = 0x77;
pub const VK_F9: u16 = 0x78;
pub const VK_F10: u16 = 0x79;
pub const VK_F11: u16 = 0x7A;
pub const VK_F12: u16 = 0x7B;
pub const VK_LMENU: u16 = 0xA4;
pub const VK_RMENU: u16 = 0xA5;
pub const VK_OEM_PLUS: u16 = 0xBB;
pub const VK_OEM_MINUS: u16 = 0xBD;

static MODS_LOADED: AtomicBool = AtomicBool::new(false);

/// Records whether at least one external mod module was loaded (`LARP_NO_MODS != 1`).
pub fn set_mods_loaded(loaded: bool) {
    MODS_LOADED.store(loaded, Ordering::Release);
    larp_gpu::set_mods_active(loaded);
}

/// Returns `true` when external mod DLLs/ASIs are loaded in this process.
pub fn mods_loaded() -> bool {
    MODS_LOADED.load(Ordering::Acquire)
}

/// Returns `true` when `Alt` + `vk` is a reserved Windows OS shortcut that must never
/// be intercepted or treated as a mod hotkey (`Alt+Tab`, `Alt+F4`, `Alt+Esc`, `Alt+Space`,
/// `Alt+PrintScreen`).
pub const fn is_os_reserved_alt_combo(vk: u16) -> bool {
    matches!(vk, VK_TAB | VK_F4 | VK_ESCAPE | VK_SPACE | VK_SNAPSHOT)
}

/// Virtual keys owned/polled by Kerosene / ASI menus that must require `Alt` held so
/// bare presses stay with the game and VODKA port.
pub const fn is_mod_guarded_vkey(vk: u16) -> bool {
    matches!(
        vk,
        VK_BACK
            | VK_RETURN
            | VK_PRIOR
            | VK_NEXT
            | VK_END
            | VK_HOME
            | VK_LEFT
            | VK_UP
            | VK_RIGHT
            | VK_DOWN
            | VK_INSERT
            | VK_DELETE
            | VK_X
            | VK_Z
            | 0x60..=0x69
            | VK_MULTIPLY
            | VK_ADD
            | VK_SUBTRACT
            | VK_F1..=VK_F12
            | VK_OEM_PLUS
            | VK_OEM_MINUS
    )
}

/// Filters Win32 `GetAsyncKeyState` / `GetKeyState` return values seen by loaded mods.
///
/// - `VK_F4` always returns `0` (`Alt+F4` is strictly OS Close, never mod menu toggle).
/// - `VK_MENU` / `VK_LMENU` / `VK_RMENU` always return `0` to mods so holding `Alt` as
///   the isolation chord never causes mods expecting unmodified keys (`F7`/`Up`/`Enter`)
///   to reject `Alt+<key>`.
/// - Mod menu/navigation keys return `0` unless `alt_down` is `true`.
/// - All other keys pass `raw_state`.
pub const fn decide_mod_key_state(vk: u16, raw_state: i16, alt_down: bool) -> i16 {
    if vk == VK_F4 || matches!(vk, VK_MENU | VK_LMENU | VK_RMENU) {
        return 0;
    }
    if is_mod_guarded_vkey(vk) && !alt_down {
        return 0;
    }
    raw_state
}

/// Returns `true` when `vk` may be processed by port hotkeys (`F5..F10`, overlay, F10 menu,
/// fallback pad/menu keys). While `Alt` is held, port/menu keys ignore the chord so `Alt+*`
/// routes cleanly to the mod menu instead of triggering both layers simultaneously.
pub const fn decide_port_hotkey_allowed(vk: u8, alt_down: bool) -> bool {
    if !alt_down {
        return true;
    }
    !matches!(
        vk as u16,
        VK_BACK
            | VK_TAB
            | VK_RETURN
            | VK_ESCAPE
            | VK_PRIOR
            | VK_NEXT
            | VK_END
            | VK_HOME
            | VK_LEFT
            | VK_UP
            | VK_RIGHT
            | VK_DOWN
            | VK_INSERT
            | VK_DELETE
            | VK_X
            | VK_Z
            | 0x60..=0x69
            | VK_MULTIPLY
            | VK_ADD
            | VK_SUBTRACT
            | VK_F1..=VK_F12
            | VK_OEM_PLUS
            | VK_OEM_MINUS
    )
}

/// Pure decision gate for ViceHook `KeyboardHandler` callbacks:
/// `(key, repeats, scanCode, isExtended, isWithAlt, wasDownBefore, isUpNow)`.
///
/// - Never forwards `VK_F4` or Windows OS `Alt+Tab`/`Alt+Esc`/`Alt+Space`/`Alt+PrtSc`.
/// - Requires `Alt` (`isWithAlt` or live OS `Alt` state) on key-down / repeat events for
///   all guarded mod keys (`F1..=F12`, arrows, Enter, Backspace, Numpad, Insert..PgDn, X/Z, +/-).
/// - Tracks whether a guarded key was pressed while `Alt` was down (`pressed_with_alt`)
///   so its corresponding key-up release still reaches the mod if the user lifts `Alt` first,
///   without ever leaking bare presses or key-ups.
pub const fn should_forward_vicehook_key(
    vk: u16,
    alt_down: bool,
    is_up_now: bool,
    pressed_with_alt: bool,
) -> bool {
    if vk == VK_F4 || (is_os_reserved_alt_combo(vk) && alt_down) {
        return false;
    }
    if is_mod_guarded_vkey(vk) {
        if is_up_now {
            return alt_down || pressed_with_alt;
        }
        return alt_down;
    }
    true
}

/// Returns `true` if `Alt+Enter` should toggle DXGI borderless fullscreen (disabled while
/// mods are loaded so `Alt+Enter` cleanly acts as mod-menu Confirm).
pub const fn should_allow_borderless_alt_enter(mods_active: bool) -> bool {
    !mods_active
}

/// Queries real OS `GetAsyncKeyState(vkey)` bypassing any IAT hooks installed on `persia.exe`
/// (e.g. Kerosene patching `persia.exe`'s 7 keyboard imports).
pub fn raw_get_async_key_state(vkey: i32) -> i16 {
    #[cfg(windows)]
    {
        imp::real_get_async_key_state(vkey)
    }
    #[cfg(not(windows))]
    {
        let _ = vkey;
        0
    }
}

/// Queries live OS `Alt` key state on Windows directly from `USER32.dll` (immune to mod IAT hooks).
pub fn host_alt_down() -> bool {
    #[cfg(windows)]
    {
        imp::real_get_async_key_state(i32::from(VK_MENU)) < 0
            || imp::real_get_async_key_state(i32::from(VK_LMENU)) < 0
            || imp::real_get_async_key_state(i32::from(VK_RMENU)) < 0
    }
    #[cfg(not(windows))]
    {
        false
    }
}

#[cfg(windows)]
mod imp {
    use super::*;
    use std::ffi::{CStr, c_void};
    use std::ptr::{copy_nonoverlapping, null_mut};
    use std::sync::{Mutex, OnceLock};
    use windows_sys::Win32::Foundation::{HWND, LPARAM, LRESULT, WPARAM};
    use windows_sys::Win32::System::LibraryLoader::{
        GetModuleFileNameW, LoadLibraryA, LoadLibraryExA, LoadLibraryExW, LoadLibraryW,
    };
    use windows_sys::Win32::System::Memory::{PAGE_READWRITE, VirtualProtect};
    use windows_sys::Win32::System::Threading::GetCurrentProcess;
    use windows_sys::Win32::UI::Input::{GetRawInputData, HRAWINPUT, RAWINPUT, RAWINPUTHEADER, RID_INPUT, RIM_TYPEKEYBOARD};
    use windows_sys::Win32::UI::Input::KeyboardAndMouse::{
        GetAsyncKeyState, GetKeyState, GetKeyboardState,
    };
    use windows_sys::Win32::UI::WindowsAndMessaging::{
        CallNextHookEx, CallWindowProcA, CallWindowProcW, GWLP_WNDPROC, GetMessageA, GetMessageW,
        HHOOK, HOOKPROC, KBDLLHOOKSTRUCT, MSG, PeekMessageA, PeekMessageW, SetWindowLongPtrA,
        SetWindowLongPtrW, SetWindowsHookExA, SetWindowsHookExW, WH_KEYBOARD, WH_KEYBOARD_LL,
        WM_CHAR, WM_KEYDOWN, WM_KEYUP, WM_SYSCHAR, WM_SYSKEYDOWN, WM_SYSKEYUP, WNDPROC,
    };

    #[link(name = "kernel32")]
    unsafe extern "system" {
        fn GetProcAddress(module: *mut c_void, proc_name: *const i8) -> *mut c_void;
        fn GetModuleHandleW(module_name: *const u16) -> *mut c_void;
        fn K32EnumProcessModules(
            process: *mut c_void,
            modules: *mut *mut c_void,
            cb: u32,
            needed: *mut u32,
        ) -> i32;
    }

    struct RealUser32 {
        get_async_key_state: Option<unsafe extern "system" fn(i32) -> i16>,
        get_key_state: Option<unsafe extern "system" fn(i32) -> i16>,
        get_keyboard_state: Option<unsafe extern "system" fn(*mut u8) -> i32>,
        get_raw_input_data: Option<unsafe extern "system" fn(HRAWINPUT, u32, *mut c_void, *mut u32, u32) -> u32>,
        peek_message_w: Option<unsafe extern "system" fn(*mut MSG, HWND, u32, u32, u32) -> i32>,
        peek_message_a: Option<unsafe extern "system" fn(*mut MSG, HWND, u32, u32, u32) -> i32>,
        get_message_w: Option<unsafe extern "system" fn(*mut MSG, HWND, u32, u32) -> i32>,
        get_message_a: Option<unsafe extern "system" fn(*mut MSG, HWND, u32, u32) -> i32>,
        set_window_long_ptr_w: Option<unsafe extern "system" fn(HWND, i32, isize) -> isize>,
        set_window_long_ptr_a: Option<unsafe extern "system" fn(HWND, i32, isize) -> isize>,
        set_windows_hook_ex_w: Option<unsafe extern "system" fn(i32, HOOKPROC, *mut c_void, u32) -> HHOOK>,
        set_windows_hook_ex_a: Option<unsafe extern "system" fn(i32, HOOKPROC, *mut c_void, u32) -> HHOOK>,
        call_next_hook_ex: Option<unsafe extern "system" fn(HHOOK, i32, WPARAM, LPARAM) -> LRESULT>,
        call_window_proc_w: Option<unsafe extern "system" fn(WNDPROC, HWND, u32, WPARAM, LPARAM) -> LRESULT>,
        call_window_proc_a: Option<unsafe extern "system" fn(WNDPROC, HWND, u32, WPARAM, LPARAM) -> LRESULT>,
    }

    static REAL_USER32: OnceLock<RealUser32> = OnceLock::new();

    unsafe fn resolve_u32<T: Copy>(u32_mod: *mut c_void, name: &CStr) -> Option<T> {
        if u32_mod.is_null() {
            return None;
        }
        // SAFETY: u32_mod is live user32.dll HMODULE and `name` is static CStr.
        let p = unsafe { GetProcAddress(u32_mod, name.as_ptr()) };
        if p.is_null() {
            None
        } else {
            // SAFETY: caller matches exact Win32 fn signature T (same pointer size).
            Some(unsafe { std::mem::transmute_copy(&p) })
        }
    }

    fn real_u32() -> &'static RealUser32 {
        REAL_USER32.get_or_init(|| {
            let name: Vec<u16> = "user32.dll\0".encode_utf16().collect();
            // SAFETY: querying real user32.dll exports once before/independent of IAT hooks.
            unsafe {
                let u32_mod = GetModuleHandleW(name.as_ptr());
                RealUser32 {
                    get_async_key_state: resolve_u32(u32_mod, c"GetAsyncKeyState"),
                    get_key_state: resolve_u32(u32_mod, c"GetKeyState"),
                    get_keyboard_state: resolve_u32(u32_mod, c"GetKeyboardState"),
                    get_raw_input_data: resolve_u32(u32_mod, c"GetRawInputData"),
                    peek_message_w: resolve_u32(u32_mod, c"PeekMessageW"),
                    peek_message_a: resolve_u32(u32_mod, c"PeekMessageA"),
                    get_message_w: resolve_u32(u32_mod, c"GetMessageW"),
                    get_message_a: resolve_u32(u32_mod, c"GetMessageA"),
                    set_window_long_ptr_w: resolve_u32(u32_mod, c"SetWindowLongPtrW"),
                    set_window_long_ptr_a: resolve_u32(u32_mod, c"SetWindowLongPtrA"),
                    set_windows_hook_ex_w: resolve_u32(u32_mod, c"SetWindowsHookExW"),
                    set_windows_hook_ex_a: resolve_u32(u32_mod, c"SetWindowsHookExA"),
                    call_next_hook_ex: resolve_u32(u32_mod, c"CallNextHookEx"),
                    call_window_proc_w: resolve_u32(u32_mod, c"CallWindowProcW"),
                    call_window_proc_a: resolve_u32(u32_mod, c"CallWindowProcA"),
                }
            }
        })
    }

    pub fn real_get_async_key_state(vkey: i32) -> i16 {
        if let Some(f) = real_u32().get_async_key_state {
            // SAFETY: real USER32!GetAsyncKeyState bypassing IAT hooks.
            unsafe { f(vkey) }
        } else {
            // SAFETY: fallback if user32 not yet resolved.
            unsafe { GetAsyncKeyState(vkey) }
        }
    }

    fn real_get_key_state(vkey: i32) -> i16 {
        if let Some(f) = real_u32().get_key_state {
            unsafe { f(vkey) }
        } else {
            unsafe { GetKeyState(vkey) }
        }
    }

    type ViceHookKbCallback =
        unsafe extern "system" fn(u32, u16, u8, i32, i32, i32, i32);
    type ViceHookRegFn = unsafe extern "system" fn(Option<ViceHookKbCallback>);

    const VH_SLOTS: usize = 8;
    static VH_HANDLERS: [std::sync::atomic::AtomicUsize; VH_SLOTS] =
        [const { std::sync::atomic::AtomicUsize::new(0) }; VH_SLOTS];
    static VH_PRESSED_WITH_ALT: [AtomicBool; 256] = [const { AtomicBool::new(false) }; 256];
    static VH_REAL_REGISTER: std::sync::atomic::AtomicUsize =
        std::sync::atomic::AtomicUsize::new(0);
    static VH_REAL_UNREGISTER: std::sync::atomic::AtomicUsize =
        std::sync::atomic::AtomicUsize::new(0);
    static DLL_NOTIFY_COOKIE: std::sync::atomic::AtomicUsize =
        std::sync::atomic::AtomicUsize::new(0);
    static DLL_NOTIFY_INIT: std::sync::Once = std::sync::Once::new();

    static HOOKED_MODULES: Mutex<Vec<usize>> = Mutex::new(Vec::new());
    static MOD_KB_HOOK: std::sync::atomic::AtomicUsize = std::sync::atomic::AtomicUsize::new(0);
    static MOD_KB_LL_HOOK: std::sync::atomic::AtomicUsize = std::sync::atomic::AtomicUsize::new(0);

    #[derive(Clone, Copy)]
    struct SubclassEntry {
        hwnd: usize,
        mod_proc: usize,
        prev_proc: usize,
        wide: bool,
    }

    static SUBCLASSES: Mutex<Vec<SubclassEntry>> = Mutex::new(Vec::new());

    fn push_subclass(entry: SubclassEntry) {
        let mut list = SUBCLASSES.lock().unwrap_or_else(|e| e.into_inner());
        if let Some(existing) = list.iter_mut().find(|e| e.hwnd == entry.hwnd) {
            *existing = entry;
        } else {
            list.push(entry);
        }
    }

    fn find_subclass(hwnd: HWND) -> Option<SubclassEntry> {
        let list = SUBCLASSES.lock().unwrap_or_else(|e| e.into_inner());
        list.iter().copied().find(|e| e.hwnd == hwnd as usize)
    }

    extern "system" fn mod_get_async_key_state(vkey: i32) -> i16 {
        let raw = real_get_async_key_state(vkey);
        let vk = u16::try_from(vkey).unwrap_or(0);
        decide_mod_key_state(vk, raw, host_alt_down())
    }

    extern "system" fn mod_get_key_state(vkey: i32) -> i16 {
        let raw = real_get_key_state(vkey);
        let vk = u16::try_from(vkey).unwrap_or(0);
        let alt_sync = real_get_key_state(i32::from(VK_MENU)) < 0 || host_alt_down();
        decide_mod_key_state(vk, raw, alt_sync)
    }

    extern "system" fn mod_get_keyboard_state(lp_key_state: *mut u8) -> i32 {
        // SAFETY: forwarded caller buffer of 256 bytes validated by GetKeyboardState.
        let ok = if let Some(f) = real_u32().get_keyboard_state {
            unsafe { f(lp_key_state) }
        } else {
            unsafe { GetKeyboardState(lp_key_state) }
        };
        if ok != 0 && !lp_key_state.is_null() {
            // SAFETY: `GetKeyboardState` always populates a 256-byte array on success.
            let keys = unsafe { std::slice::from_raw_parts_mut(lp_key_state, 256) };
            let alt_down = (keys[usize::from(VK_MENU)] & 0x80) != 0
                || (keys[usize::from(VK_LMENU)] & 0x80) != 0
                || (keys[usize::from(VK_RMENU)] & 0x80) != 0
                || host_alt_down();
            keys[usize::from(VK_F4)] &= !0x81;
            keys[usize::from(VK_MENU)] &= !0x81;
            keys[usize::from(VK_LMENU)] &= !0x81;
            keys[usize::from(VK_RMENU)] &= !0x81;
            if !alt_down {
                for (vk, state) in keys.iter_mut().enumerate() {
                    if is_mod_guarded_vkey(vk as u16) {
                        *state &= !0x81;
                    }
                }
            }
        }
        ok
    }

    extern "system" fn mod_get_raw_input_data(
        h_raw_input: HRAWINPUT,
        ui_command: u32,
        p_data: *mut c_void,
        pcb_size: *mut u32,
        cb_size_header: u32,
    ) -> u32 {
        // SAFETY: standard Win32 GetRawInputData call directly via USER32.
        let res = if let Some(f) = real_u32().get_raw_input_data {
            unsafe { f(h_raw_input, ui_command, p_data, pcb_size, cb_size_header) }
        } else {
            unsafe { GetRawInputData(h_raw_input, ui_command, p_data, pcb_size, cb_size_header) }
        };
        if res != u32::MAX
            && ui_command == RID_INPUT
            && !p_data.is_null()
            && (res as usize) >= std::mem::size_of::<RAWINPUTHEADER>()
        {
            // SAFETY: `res` bytes initialized by GetRawInputData starting with RAWINPUT.
            unsafe {
                let raw = &mut *(p_data.cast::<RAWINPUT>());
                if raw.header.dwType == RIM_TYPEKEYBOARD
                    && (res as usize) >= std::mem::size_of::<RAWINPUT>()
                {
                    let vk = raw.data.keyboard.VKey;
                    if vk == VK_F4
                        || matches!(vk, VK_MENU | VK_LMENU | VK_RMENU)
                        || (is_mod_guarded_vkey(vk) && !host_alt_down())
                    {
                        raw.data.keyboard.VKey = 0;
                    }
                }
            }
        }
        res
    }

    extern "system" fn filtered_mod_wndproc(
        hwnd: HWND,
        msg: u32,
        wparam: WPARAM,
        lparam: LPARAM,
    ) -> LRESULT {
        let Some(entry) = find_subclass(hwnd) else {
            return 0;
        };
        let call_prev = |m: u32, wp: WPARAM, lp: LPARAM| unsafe {
            let proc_fn: WNDPROC = std::mem::transmute(entry.prev_proc);
            if entry.wide {
                if let Some(f) = real_u32().call_window_proc_w {
                    f(proc_fn, hwnd, m, wp, lp)
                } else {
                    CallWindowProcW(proc_fn, hwnd, m, wp, lp)
                }
            } else if let Some(f) = real_u32().call_window_proc_a {
                f(proc_fn, hwnd, m, wp, lp)
            } else {
                CallWindowProcA(proc_fn, hwnd, m, wp, lp)
            }
        };
        let call_mod = |m: u32, wp: WPARAM, lp: LPARAM| unsafe {
            let proc_fn: unsafe extern "system" fn(HWND, u32, WPARAM, LPARAM) -> LRESULT =
                std::mem::transmute(entry.mod_proc);
            proc_fn(hwnd, m, wp, lp)
        };
        let vk = u16::try_from(wparam & 0xFFFF).unwrap_or(0);
        let alt_down = ((lparam & (1 << 29)) != 0) || host_alt_down();
        match msg {
            WM_KEYDOWN | WM_KEYUP | WM_CHAR => {
                if vk == VK_F4 || matches!(vk, VK_MENU | VK_LMENU | VK_RMENU) || (is_mod_guarded_vkey(vk) && !alt_down) {
                    return call_prev(msg, wparam, lparam);
                }
            }
            WM_SYSKEYDOWN | WM_SYSKEYUP | WM_SYSCHAR => {
                if is_os_reserved_alt_combo(vk) || matches!(vk, VK_MENU | VK_LMENU | VK_RMENU) {
                    return call_prev(msg, wparam, lparam);
                }
                if is_mod_guarded_vkey(vk) && alt_down {
                    // Translate Alt+<key> WM_SYS* to plain WM_* with Alt bit cleared so single-key
                    // mod bindings (`F7`, arrows, Enter, F9) trigger inside the mod cleanly.
                    let plain_msg = match msg {
                        WM_SYSKEYDOWN => WM_KEYDOWN,
                        WM_SYSKEYUP => WM_KEYUP,
                        _ => WM_CHAR,
                    };
                    let plain_lparam = lparam & !(1isize << 29);
                    return call_mod(plain_msg, wparam, plain_lparam);
                }
            }
            _ => {}
        }
        call_mod(msg, wparam, lparam)
    }

    extern "system" fn mod_set_window_long_ptr_w(
        hwnd: HWND,
        n_index: i32,
        dw_new_long: isize,
    ) -> isize {
        let real_set = real_u32().set_window_long_ptr_w;
        if n_index == GWLP_WNDPROC && dw_new_long != 0 {
            // SAFETY: replacing window proc with filtering trampoline on live HWND.
            let prev = unsafe {
                if let Some(f) = real_set {
                    f(hwnd, GWLP_WNDPROC, filtered_mod_wndproc as *const () as isize)
                } else {
                    SetWindowLongPtrW(
                        hwnd,
                        GWLP_WNDPROC,
                        filtered_mod_wndproc as *const () as isize,
                    )
                }
            };
            push_subclass(SubclassEntry {
                hwnd: hwnd as usize,
                mod_proc: dw_new_long as usize,
                prev_proc: prev as usize,
                wide: true,
            });
            return prev;
        }
        // SAFETY: forwarded unmodified.
        unsafe {
            if let Some(f) = real_set {
                f(hwnd, n_index, dw_new_long)
            } else {
                SetWindowLongPtrW(hwnd, n_index, dw_new_long)
            }
        }
    }

    extern "system" fn mod_set_window_long_ptr_a(
        hwnd: HWND,
        n_index: i32,
        dw_new_long: isize,
    ) -> isize {
        let real_set = real_u32().set_window_long_ptr_a;
        if n_index == GWLP_WNDPROC && dw_new_long != 0 {
            // SAFETY: replacing window proc with filtering trampoline on live HWND.
            let prev = unsafe {
                if let Some(f) = real_set {
                    f(hwnd, GWLP_WNDPROC, filtered_mod_wndproc as *const () as isize)
                } else {
                    SetWindowLongPtrA(
                        hwnd,
                        GWLP_WNDPROC,
                        filtered_mod_wndproc as *const () as isize,
                    )
                }
            };
            push_subclass(SubclassEntry {
                hwnd: hwnd as usize,
                mod_proc: dw_new_long as usize,
                prev_proc: prev as usize,
                wide: false,
            });
            return prev;
        }
        // SAFETY: forwarded unmodified.
        unsafe {
            if let Some(f) = real_set {
                f(hwnd, n_index, dw_new_long)
            } else {
                SetWindowLongPtrA(hwnd, n_index, dw_new_long)
            }
        }
    }

    fn hook_if_mod_handle(handle: *mut c_void) {
        if handle.is_null() {
            return;
        }
        let mut buf = [0u16; 512];
        // SAFETY: handle is a live HMODULE returned by LoadLibrary*.
        let len = unsafe { GetModuleFileNameW(handle, buf.as_mut_ptr(), buf.len() as u32) };
        if len == 0 {
            return;
        }
        let path_str = String::from_utf16_lossy(&buf[..len as usize]);
        let lower = path_str.to_ascii_lowercase();
        if lower.ends_with(".asi") || lower.contains("\\mods\\") || lower.contains("/mods/") {
            install_for_module(handle, Path::new(&path_str));
        }
    }

    extern "system" fn mod_load_library_w(name: *const u16) -> *mut c_void {
        // SAFETY: forwarded to system LoadLibraryW.
        let handle = unsafe { LoadLibraryW(name) };
        hook_if_mod_handle(handle);
        handle
    }

    extern "system" fn mod_load_library_a(name: *const i8) -> *mut c_void {
        // SAFETY: forwarded to system LoadLibraryA.
        let handle = unsafe { LoadLibraryA(name.cast()) };
        hook_if_mod_handle(handle);
        handle
    }

    extern "system" fn mod_load_library_ex_w(
        name: *const u16,
        file: *mut c_void,
        flags: u32,
    ) -> *mut c_void {
        // SAFETY: forwarded to system LoadLibraryExW.
        let handle = unsafe { LoadLibraryExW(name, file, flags) };
        hook_if_mod_handle(handle);
        handle
    }

    extern "system" fn mod_load_library_ex_a(
        name: *const i8,
        file: *mut c_void,
        flags: u32,
    ) -> *mut c_void {
        // SAFETY: forwarded to system LoadLibraryExA.
        let handle = unsafe { LoadLibraryExA(name.cast(), file, flags) };
        hook_if_mod_handle(handle);
        handle
    }

    fn filter_mod_peeked_msg(msg: *mut MSG) {
        if msg.is_null() {
            return;
        }
        // SAFETY: valid initialized MSG populated by PeekMessage*/GetMessage*.
        let m = unsafe { &mut *msg };
        let vk = u16::try_from(m.wParam & 0xFFFF).unwrap_or(0);
        let alt_down = ((m.lParam & (1 << 29)) != 0) || host_alt_down();
        match m.message {
            WM_KEYDOWN | WM_KEYUP | WM_CHAR => {
                if vk == VK_F4 || matches!(vk, VK_MENU | VK_LMENU | VK_RMENU) || (is_mod_guarded_vkey(vk) && !alt_down) {
                    m.wParam = 0;
                }
            }
            WM_SYSKEYDOWN | WM_SYSKEYUP | WM_SYSCHAR => {
                if is_os_reserved_alt_combo(vk) || matches!(vk, VK_MENU | VK_LMENU | VK_RMENU) || (is_mod_guarded_vkey(vk) && !alt_down) {
                    m.wParam = 0;
                } else if is_mod_guarded_vkey(vk) && alt_down {
                    m.message = match m.message {
                        WM_SYSKEYDOWN => WM_KEYDOWN,
                        WM_SYSKEYUP => WM_KEYUP,
                        _ => WM_CHAR,
                    };
                    m.lParam &= !(1isize << 29);
                }
            }
            _ => {}
        }
    }

    extern "system" fn mod_peek_message_w(
        lp_msg: *mut MSG,
        hwnd: HWND,
        filter_min: u32,
        filter_max: u32,
        remove_msg: u32,
    ) -> i32 {
        // SAFETY: direct Win32 PeekMessageW bypassing IAT hooks.
        let ok = if let Some(f) = real_u32().peek_message_w {
            unsafe { f(lp_msg, hwnd, filter_min, filter_max, remove_msg) }
        } else {
            unsafe { PeekMessageW(lp_msg, hwnd, filter_min, filter_max, remove_msg) }
        };
        if ok != 0 {
            filter_mod_peeked_msg(lp_msg);
        }
        ok
    }

    extern "system" fn mod_peek_message_a(
        lp_msg: *mut MSG,
        hwnd: HWND,
        filter_min: u32,
        filter_max: u32,
        remove_msg: u32,
    ) -> i32 {
        // SAFETY: direct Win32 PeekMessageA bypassing IAT hooks.
        let ok = if let Some(f) = real_u32().peek_message_a {
            unsafe { f(lp_msg, hwnd, filter_min, filter_max, remove_msg) }
        } else {
            unsafe { PeekMessageA(lp_msg, hwnd, filter_min, filter_max, remove_msg) }
        };
        if ok != 0 {
            filter_mod_peeked_msg(lp_msg);
        }
        ok
    }

    extern "system" fn mod_get_message_w(
        lp_msg: *mut MSG,
        hwnd: HWND,
        filter_min: u32,
        filter_max: u32,
    ) -> i32 {
        // SAFETY: direct Win32 GetMessageW bypassing IAT hooks.
        let ok = if let Some(f) = real_u32().get_message_w {
            unsafe { f(lp_msg, hwnd, filter_min, filter_max) }
        } else {
            unsafe { GetMessageW(lp_msg, hwnd, filter_min, filter_max) }
        };
        if ok > 0 {
            filter_mod_peeked_msg(lp_msg);
        }
        ok
    }

    extern "system" fn mod_get_message_a(
        lp_msg: *mut MSG,
        hwnd: HWND,
        filter_min: u32,
        filter_max: u32,
    ) -> i32 {
        // SAFETY: direct Win32 GetMessageA bypassing IAT hooks.
        let ok = if let Some(f) = real_u32().get_message_a {
            unsafe { f(lp_msg, hwnd, filter_min, filter_max) }
        } else {
            unsafe { GetMessageA(lp_msg, hwnd, filter_min, filter_max) }
        };
        if ok > 0 {
            filter_mod_peeked_msg(lp_msg);
        }
        ok
    }

    fn dispatch_vh_slot(
        slot: usize,
        key: u32,
        repeats: u16,
        scan_code: u8,
        is_extended: i32,
        is_with_alt: i32,
        was_down_before: i32,
        is_up_now: i32,
    ) {
        let vk = u16::try_from(key & 0xFFFF).unwrap_or(0);
        if matches!(vk, VK_MENU | VK_LMENU | VK_RMENU) {
            return;
        }
        let alt_down = (is_with_alt != 0) || host_alt_down();
        let up = is_up_now != 0;
        let idx = usize::from(vk & 0xFF);
        let was_pressed = if (vk as usize) < 256 {
            VH_PRESSED_WITH_ALT[idx].load(Ordering::Acquire)
        } else {
            false
        };
        if !should_forward_vicehook_key(vk, alt_down, up, was_pressed) {
            return;
        }
        if (vk as usize) < 256 {
            if !up && alt_down {
                VH_PRESSED_WITH_ALT[idx].store(true, Ordering::Release);
            } else if up {
                VH_PRESSED_WITH_ALT[idx].store(false, Ordering::Release);
            }
        }
        let target = VH_HANDLERS[slot].load(Ordering::Acquire);
        if target != 0 {
            // SAFETY: validated ViceHook KeyboardHandler callback registered by an ASI mod.
            // Pass `is_with_alt = 0` so single-key mod binds (`F7`, arrows, Enter, `F9`)
            // trigger when activated via our `Alt+<key>` isolation chord.
            let cb: ViceHookKbCallback = unsafe { std::mem::transmute(target) };
            unsafe {
                cb(
                    key,
                    repeats,
                    scan_code,
                    is_extended,
                    0,
                    was_down_before,
                    is_up_now,
                );
            }
        }
    }

    macro_rules! vh_trampoline {
        ($name:ident, $slot:expr) => {
            unsafe extern "system" fn $name(
                key: u32,
                repeats: u16,
                scan_code: u8,
                is_extended: i32,
                is_with_alt: i32,
                was_down_before: i32,
                is_up_now: i32,
            ) {
                dispatch_vh_slot(
                    $slot,
                    key,
                    repeats,
                    scan_code,
                    is_extended,
                    is_with_alt,
                    was_down_before,
                    is_up_now,
                );
            }
        };
    }

    vh_trampoline!(vh_handler_0, 0);
    vh_trampoline!(vh_handler_1, 1);
    vh_trampoline!(vh_handler_2, 2);
    vh_trampoline!(vh_handler_3, 3);
    vh_trampoline!(vh_handler_4, 4);
    vh_trampoline!(vh_handler_5, 5);
    vh_trampoline!(vh_handler_6, 6);
    vh_trampoline!(vh_handler_7, 7);

    const VH_TRAMPOLINES: [ViceHookKbCallback; VH_SLOTS] = [
        vh_handler_0,
        vh_handler_1,
        vh_handler_2,
        vh_handler_3,
        vh_handler_4,
        vh_handler_5,
        vh_handler_6,
        vh_handler_7,
    ];

    fn ensure_vicehook_fns() {
        if VH_REAL_REGISTER.load(Ordering::Acquire) != 0 {
            return;
        }
        let name: Vec<u16> = "vicehook.dll\0".encode_utf16().collect();
        // SAFETY: querying already-loaded ViceHook.dll handle in process.
        let vh = unsafe { GetModuleHandleW(name.as_ptr()) };
        if vh.is_null() {
            return;
        }
        // SAFETY: ASCII export names on loaded ViceHook.dll.
        unsafe {
            let reg = GetProcAddress(vh, c"keyboardHandlerRegister".as_ptr());
            if !reg.is_null() {
                let _ = VH_REAL_REGISTER.compare_exchange(
                    0,
                    reg as usize,
                    Ordering::AcqRel,
                    Ordering::Acquire,
                );
            }
            let unreg = GetProcAddress(vh, c"keyboardHandlerUnregister".as_ptr());
            if !unreg.is_null() {
                let _ = VH_REAL_UNREGISTER.compare_exchange(
                    0,
                    unreg as usize,
                    Ordering::AcqRel,
                    Ordering::Acquire,
                );
            }
        }
    }

    extern "system" fn mod_keyboard_handler_register(cb: Option<ViceHookKbCallback>) {
        ensure_vicehook_fns();
        let Some(orig_cb) = cb else { return };
        let orig_addr = orig_cb as *const () as usize;
        let real = VH_REAL_REGISTER.load(Ordering::Acquire);
        if real == 0 {
            return;
        }
        let mut chosen_slot = None;
        for (i, slot) in VH_HANDLERS.iter().enumerate() {
            if slot.load(Ordering::Acquire) == orig_addr {
                chosen_slot = Some(i);
                break;
            }
        }
        if chosen_slot.is_none() {
            for (i, slot) in VH_HANDLERS.iter().enumerate() {
                if slot
                    .compare_exchange(0, orig_addr, Ordering::AcqRel, Ordering::Acquire)
                    .is_ok()
                {
                    chosen_slot = Some(i);
                    break;
                }
            }
        }
        // SAFETY: calling real ViceHook keyboardHandlerRegister with our gated trampoline (or raw on >8 handlers).
        let reg_fn: ViceHookRegFn = unsafe { std::mem::transmute(real) };
        let target = chosen_slot.map_or(orig_cb, |i| VH_TRAMPOLINES[i]);
        unsafe { reg_fn(Some(target)) };
    }

    extern "system" fn mod_keyboard_handler_unregister(cb: Option<ViceHookKbCallback>) {
        ensure_vicehook_fns();
        let Some(orig_cb) = cb else { return };
        let orig_addr = orig_cb as *const () as usize;
        let real = VH_REAL_UNREGISTER.load(Ordering::Acquire);
        if real == 0 {
            return;
        }
        let mut found_slot = None;
        for (i, slot) in VH_HANDLERS.iter().enumerate() {
            if slot
                .compare_exchange(orig_addr, 0, Ordering::AcqRel, Ordering::Acquire)
                .is_ok()
            {
                found_slot = Some(i);
                break;
            }
        }
        // SAFETY: calling real ViceHook keyboardHandlerUnregister with matching trampoline.
        let unreg_fn: ViceHookRegFn = unsafe { std::mem::transmute(real) };
        let target = found_slot.map_or(orig_cb, |i| VH_TRAMPOLINES[i]);
        unsafe { unreg_fn(Some(target)) };
    }

    fn real_call_next_hook_ex(code: i32, wparam: WPARAM, lparam: LPARAM) -> LRESULT {
        if let Some(f) = real_u32().call_next_hook_ex {
            unsafe { f(null_mut(), code, wparam, lparam) }
        } else {
            unsafe { CallNextHookEx(null_mut(), code, wparam, lparam) }
        }
    }

    extern "system" fn filtered_mod_kb_hook(code: i32, wparam: WPARAM, lparam: LPARAM) -> LRESULT {
        let target = MOD_KB_HOOK.load(Ordering::Acquire);
        let mut forwarded_lparam = lparam;
        if code >= 0 {
            let vk = u16::try_from(wparam & 0xFFFF).unwrap_or(0);
            let alt_down = ((lparam & (1 << 29)) != 0) || host_alt_down();
            if vk == VK_F4
                || matches!(vk, VK_MENU | VK_LMENU | VK_RMENU)
                || (is_os_reserved_alt_combo(vk) && alt_down)
                || (is_mod_guarded_vkey(vk) && !alt_down)
            {
                return real_call_next_hook_ex(code, wparam, lparam);
            }
            if is_mod_guarded_vkey(vk) && alt_down {
                forwarded_lparam &= !(1isize << 29);
            }
        }
        if target != 0 {
            // SAFETY: saved original HOOKPROC pointer.
            let cb: unsafe extern "system" fn(i32, WPARAM, LPARAM) -> LRESULT =
                unsafe { std::mem::transmute(target) };
            unsafe { cb(code, wparam, forwarded_lparam) }
        } else {
            real_call_next_hook_ex(code, wparam, lparam)
        }
    }

    extern "system" fn filtered_mod_kb_ll_hook(code: i32, wparam: WPARAM, lparam: LPARAM) -> LRESULT {
        let target = MOD_KB_LL_HOOK.load(Ordering::Acquire);
        let mut copied_kb: Option<KBDLLHOOKSTRUCT> = None;
        if code >= 0 && lparam != 0 {
            // SAFETY: for WH_KEYBOARD_LL, lparam points to KBDLLHOOKSTRUCT when code >= 0.
            let kb = unsafe { &*(lparam as *const KBDLLHOOKSTRUCT) };
            let vk = u16::try_from(kb.vkCode).unwrap_or(0);
            let alt_down = ((kb.flags & 0x20) != 0) || host_alt_down();
            if vk == VK_F4
                || matches!(vk, VK_MENU | VK_LMENU | VK_RMENU)
                || (is_os_reserved_alt_combo(vk) && alt_down)
                || (is_mod_guarded_vkey(vk) && !alt_down)
            {
                return real_call_next_hook_ex(code, wparam, lparam);
            }
            if is_mod_guarded_vkey(vk) && alt_down {
                let mut clean = *kb;
                clean.flags &= !0x20;
                copied_kb = Some(clean);
            }
        }
        if target != 0 {
            // SAFETY: saved original low-level HOOKPROC pointer.
            let cb: unsafe extern "system" fn(i32, WPARAM, LPARAM) -> LRESULT =
                unsafe { std::mem::transmute(target) };
            let lp = copied_kb
                .as_ref()
                .map_or(lparam, |k| (&raw const *k) as LPARAM);
            unsafe { cb(code, wparam, lp) }
        } else {
            real_call_next_hook_ex(code, wparam, lparam)
        }
    }

    extern "system" fn mod_set_windows_hook_ex_w(
        id_hook: i32,
        lpfn: HOOKPROC,
        hmod: *mut c_void,
        thread_id: u32,
    ) -> HHOOK {
        let hooked = match (id_hook, lpfn) {
            (WH_KEYBOARD, Some(cb)) => {
                MOD_KB_HOOK.store(cb as *const () as usize, Ordering::Release);
                Some(filtered_mod_kb_hook as unsafe extern "system" fn(i32, WPARAM, LPARAM) -> LRESULT)
            }
            (WH_KEYBOARD_LL, Some(cb)) => {
                MOD_KB_LL_HOOK.store(cb as *const () as usize, Ordering::Release);
                Some(filtered_mod_kb_ll_hook as unsafe extern "system" fn(i32, WPARAM, LPARAM) -> LRESULT)
            }
            _ => lpfn,
        };
        if let Some(f) = real_u32().set_windows_hook_ex_w {
            unsafe { f(id_hook, hooked, hmod, thread_id) }
        } else {
            unsafe { SetWindowsHookExW(id_hook, hooked, hmod, thread_id) }
        }
    }

    extern "system" fn mod_set_windows_hook_ex_a(
        id_hook: i32,
        lpfn: HOOKPROC,
        hmod: *mut c_void,
        thread_id: u32,
    ) -> HHOOK {
        let hooked = match (id_hook, lpfn) {
            (WH_KEYBOARD, Some(cb)) => {
                MOD_KB_HOOK.store(cb as *const () as usize, Ordering::Release);
                Some(filtered_mod_kb_hook as unsafe extern "system" fn(i32, WPARAM, LPARAM) -> LRESULT)
            }
            (WH_KEYBOARD_LL, Some(cb)) => {
                MOD_KB_LL_HOOK.store(cb as *const () as usize, Ordering::Release);
                Some(filtered_mod_kb_ll_hook as unsafe extern "system" fn(i32, WPARAM, LPARAM) -> LRESULT)
            }
            _ => lpfn,
        };
        if let Some(f) = real_u32().set_windows_hook_ex_a {
            unsafe { f(id_hook, hooked, hmod, thread_id) }
        } else {
            unsafe { SetWindowsHookExA(id_hook, hooked, hmod, thread_id) }
        }
    }

    extern "system" fn mod_get_proc_address(module: *mut c_void, proc_name: *const i8) -> *mut c_void {
        // SAFETY: forwarded to kernel32 GetProcAddress; ordinal lookups have high word == 0.
        let raw = unsafe { GetProcAddress(module, proc_name) };
        if raw.is_null() || (proc_name as usize) < 0x10000 {
            return raw;
        }
        // SAFETY: non-ordinal proc_name is a NUL-terminated C string.
        let name = unsafe { CStr::from_ptr(proc_name).to_bytes() };
        match name {
            b"GetAsyncKeyState" => mod_get_async_key_state as *const () as *mut c_void,
            b"GetKeyState" => mod_get_key_state as *const () as *mut c_void,
            b"GetKeyboardState" => mod_get_keyboard_state as *const () as *mut c_void,
            b"GetRawInputData" => mod_get_raw_input_data as *const () as *mut c_void,
            b"SetWindowLongPtrW" => mod_set_window_long_ptr_w as *const () as *mut c_void,
            b"SetWindowLongPtrA" => mod_set_window_long_ptr_a as *const () as *mut c_void,
            b"PeekMessageW" => mod_peek_message_w as *const () as *mut c_void,
            b"PeekMessageA" => mod_peek_message_a as *const () as *mut c_void,
            b"GetMessageW" => mod_get_message_w as *const () as *mut c_void,
            b"GetMessageA" => mod_get_message_a as *const () as *mut c_void,
            b"SetWindowsHookExW" => mod_set_windows_hook_ex_w as *const () as *mut c_void,
            b"SetWindowsHookExA" => mod_set_windows_hook_ex_a as *const () as *mut c_void,
            b"keyboardHandlerRegister" => {
                let _ = VH_REAL_REGISTER.compare_exchange(0, raw as usize, Ordering::AcqRel, Ordering::Acquire);
                mod_keyboard_handler_register as *const () as *mut c_void
            }
            b"keyboardHandlerUnregister" => {
                let _ = VH_REAL_UNREGISTER.compare_exchange(0, raw as usize, Ordering::AcqRel, Ordering::Acquire);
                mod_keyboard_handler_unregister as *const () as *mut c_void
            }
            b"LoadLibraryW" => mod_load_library_w as *const () as *mut c_void,
            b"LoadLibraryA" => mod_load_library_a as *const () as *mut c_void,
            b"LoadLibraryExW" => mod_load_library_ex_w as *const () as *mut c_void,
            b"LoadLibraryExA" => mod_load_library_ex_a as *const () as *mut c_void,
            _ => raw,
        }
    }

    #[repr(C)]
    #[derive(Clone, Copy)]
    struct ImportDescriptor {
        original_first_thunk: u32,
        time_date_stamp: u32,
        forwarder_chain: u32,
        name: u32,
        first_thunk: u32,
    }

    fn read_u16(base: *const u8, off: usize) -> u16 {
        let mut bytes = [0u8; 2];
        // SAFETY: caller verifies `off + 2 <= image_size`.
        unsafe { copy_nonoverlapping(base.add(off), bytes.as_mut_ptr(), 2) };
        u16::from_le_bytes(bytes)
    }

    fn read_u32(base: *const u8, off: usize) -> u32 {
        let mut bytes = [0u8; 4];
        // SAFETY: caller verifies `off + 4 <= image_size`.
        unsafe { copy_nonoverlapping(base.add(off), bytes.as_mut_ptr(), 4) };
        u32::from_le_bytes(bytes)
    }

    pub fn install_for_module(module: *mut c_void, path: &Path) {
        if module.is_null() {
            return;
        }
        {
            let mut hooked = HOOKED_MODULES.lock().unwrap_or_else(|e| e.into_inner());
            if hooked.contains(&(module as usize)) {
                return;
            }
            hooked.push(module as usize);
        }
        let base = module.cast::<u8>();
        // SAFETY: parsing PE64 headers of a loaded module mapped in this process.
        unsafe {
            if read_u16(base, 0) != 0x5A4D {
                return;
            }
            let e_lfanew = read_u32(base, 0x3C) as usize;
            if e_lfanew > 0x4000 || read_u32(base, e_lfanew) != 0x0000_4550 {
                return;
            }
            let opt = e_lfanew + 24;
            if read_u16(base, opt) != 0x020B {
                return;
            }
            let size_of_image = read_u32(base, opt + 56) as usize;
            let import_rva = read_u32(base, opt + 120) as usize;
            let import_size = read_u32(base, opt + 124) as usize;
            if import_rva == 0
                || import_size == 0
                || import_rva + std::mem::size_of::<ImportDescriptor>() > size_of_image
            {
                return;
            }
            let mut desc_off = import_rva;
            let mut patched = 0usize;
            while desc_off + std::mem::size_of::<ImportDescriptor>() <= size_of_image {
                let mut desc = ImportDescriptor {
                    original_first_thunk: 0,
                    time_date_stamp: 0,
                    forwarder_chain: 0,
                    name: 0,
                    first_thunk: 0,
                };
                copy_nonoverlapping(
                    base.add(desc_off),
                    (&raw mut desc).cast::<u8>(),
                    std::mem::size_of::<ImportDescriptor>(),
                );
                desc_off += std::mem::size_of::<ImportDescriptor>();
                if desc.name == 0 || desc.first_thunk == 0 {
                    break;
                }
                let name_rva = desc.name as usize;
                if name_rva >= size_of_image {
                    continue;
                }
                let Ok(dll_name) = CStr::from_ptr(base.add(name_rva).cast()).to_str() else {
                    continue;
                };
                let dll_lower = dll_name.to_ascii_lowercase();
                let is_user32 = dll_lower == "user32.dll";
                let is_vicehook = dll_lower == "vicehook.dll";
                let is_kernel32 = dll_lower == "kernel32.dll"
                    || dll_lower == "kernelbase.dll"
                    || dll_lower.starts_with("api-ms-win-core-libraryloader-");
                if !is_user32 && !is_kernel32 && !is_vicehook {
                    continue;
                }
                let ilt_rva = if desc.original_first_thunk != 0 {
                    desc.original_first_thunk as usize
                } else {
                    desc.first_thunk as usize
                };
                let iat_rva = desc.first_thunk as usize;
                let mut idx = 0usize;
                loop {
                    let ilt_off = ilt_rva + idx * 8;
                    let iat_off = iat_rva + idx * 8;
                    if ilt_off + 8 > size_of_image || iat_off + 8 > size_of_image {
                        break;
                    }
                    let ilt_val = *(base.add(ilt_off).cast::<u64>());
                    if ilt_val == 0 {
                        break;
                    }
                    idx += 1;
                    if (ilt_val & (1u64 << 63)) != 0 {
                        continue;
                    }
                    let hint_rva = (ilt_val & 0x7FFF_FFFF) as usize;
                    if hint_rva + 3 >= size_of_image {
                        continue;
                    }
                    let fn_name = CStr::from_ptr(base.add(hint_rva + 2).cast()).to_bytes();
                    let replacement: Option<usize> = if is_user32 {
                        match fn_name {
                            b"GetAsyncKeyState" => Some(mod_get_async_key_state as *const () as usize),
                            b"GetKeyState" => Some(mod_get_key_state as *const () as usize),
                            b"GetKeyboardState" => Some(mod_get_keyboard_state as *const () as usize),
                            b"GetRawInputData" => Some(mod_get_raw_input_data as *const () as usize),
                            b"SetWindowLongPtrW" => {
                                Some(mod_set_window_long_ptr_w as *const () as usize)
                            }
                            b"SetWindowLongPtrA" => {
                                Some(mod_set_window_long_ptr_a as *const () as usize)
                            }
                            b"PeekMessageW" => Some(mod_peek_message_w as *const () as usize),
                            b"PeekMessageA" => Some(mod_peek_message_a as *const () as usize),
                            b"GetMessageW" => Some(mod_get_message_w as *const () as usize),
                            b"GetMessageA" => Some(mod_get_message_a as *const () as usize),
                            b"SetWindowsHookExW" => {
                                Some(mod_set_windows_hook_ex_w as *const () as usize)
                            }
                            b"SetWindowsHookExA" => {
                                Some(mod_set_windows_hook_ex_a as *const () as usize)
                            }
                            _ => None,
                        }
                    } else if is_vicehook {
                        match fn_name {
                            b"keyboardHandlerRegister" => {
                                let cur = *(base.add(iat_off).cast::<usize>());
                                if cur != 0
                                    && cur != (mod_keyboard_handler_register as *const () as usize)
                                {
                                    let _ = VH_REAL_REGISTER.compare_exchange(
                                        0,
                                        cur,
                                        Ordering::AcqRel,
                                        Ordering::Acquire,
                                    );
                                }
                                Some(mod_keyboard_handler_register as *const () as usize)
                            }
                            b"keyboardHandlerUnregister" => {
                                let cur = *(base.add(iat_off).cast::<usize>());
                                if cur != 0
                                    && cur
                                        != (mod_keyboard_handler_unregister as *const () as usize)
                                {
                                    let _ = VH_REAL_UNREGISTER.compare_exchange(
                                        0,
                                        cur,
                                        Ordering::AcqRel,
                                        Ordering::Acquire,
                                    );
                                }
                                Some(mod_keyboard_handler_unregister as *const () as usize)
                            }
                            _ => None,
                        }
                    } else {
                        match fn_name {
                            b"GetProcAddress" => Some(mod_get_proc_address as *const () as usize),
                            b"LoadLibraryW" => Some(mod_load_library_w as *const () as usize),
                            b"LoadLibraryA" => Some(mod_load_library_a as *const () as usize),
                            b"LoadLibraryExW" => Some(mod_load_library_ex_w as *const () as usize),
                            b"LoadLibraryExA" => Some(mod_load_library_ex_a as *const () as usize),
                            _ => None,
                        }
                    };
                    let Some(target_fn) = replacement else {
                        continue;
                    };
                    let slot = base.add(iat_off).cast::<usize>();
                    let mut old_prot = 0u32;
                    if VirtualProtect(
                        slot.cast::<c_void>(),
                        std::mem::size_of::<usize>(),
                        PAGE_READWRITE,
                        &mut old_prot,
                    ) != 0
                    {
                        *slot = target_fn;
                        let mut dummy = 0u32;
                        let _ = VirtualProtect(
                            slot.cast::<c_void>(),
                            std::mem::size_of::<usize>(),
                            old_prot,
                            &mut dummy,
                        );
                        patched += 1;
                    }
                }
            }
            let _ = (patched, null_mut::<c_void>());
            if patched > 0 {
                set_mods_loaded(true);
                tracing::info!(
                    module = %path.display(),
                    patched,
                    "mod hotkeys: isolated Win32 keyboard/menu inputs under Alt+<key>"
                );
            }
        }
    }

    /// Scans all loaded process modules (catching `.asi` plugins loaded inside `DllMain` or
    /// worker threads of `ViceHook.dll`, such as `Kerosene.asi`) and installs IAT hooks.
    pub fn install_all_loaded_mods() {
        let mut modules = [null_mut::<c_void>(); 512];
        let mut needed = 0u32;
        // SAFETY: querying loaded module handles of the current process.
        let ok = unsafe {
            K32EnumProcessModules(
                GetCurrentProcess(),
                modules.as_mut_ptr(),
                std::mem::size_of_val(&modules) as u32,
                &mut needed,
            )
        };
        if ok == 0 {
            return;
        }
        let count = ((needed as usize) / std::mem::size_of::<*mut c_void>()).min(modules.len());
        for &handle in &modules[..count] {
            hook_if_mod_handle(handle);
        }
    }

    pub fn refresh_if_needed() {
        static TICKS: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
        let tick = TICKS.fetch_add(1, Ordering::Relaxed);
        // Scan during initial polls and periodically (~1 Hz) for delayed ASI loads.
        if tick <= 10 || tick % 120 == 0 {
            install_all_loaded_mods();
        }
    }

    #[repr(C)]
    struct UnicodeString {
        length: u16,
        maximum_length: u16,
        buffer: *const u16,
    }

    #[repr(C)]
    struct LdrDllLoadedNotificationData {
        flags: u32,
        full_dll_name: *const UnicodeString,
        base_dll_name: *const UnicodeString,
        dll_base: *mut c_void,
        size_of_image: u32,
    }

    const LDR_DLL_NOTIFICATION_REASON_LOADED: u32 = 1;

    unsafe extern "system" fn dll_load_callback(
        reason: u32,
        data: *const LdrDllLoadedNotificationData,
        _context: *mut c_void,
    ) {
        if reason != LDR_DLL_NOTIFICATION_REASON_LOADED || data.is_null() {
            return;
        }
        // SAFETY: LdrRegisterDllNotification supplies valid LdrDllLoadedNotificationData on load.
        let info = unsafe { &*data };
        if info.dll_base.is_null() || info.full_dll_name.is_null() {
            return;
        }
        // SAFETY: valid UNICODE_STRING for mapped DLL path before DllMain executes.
        let u = unsafe { &*info.full_dll_name };
        if u.buffer.is_null() || u.length == 0 {
            return;
        }
        let units = usize::from(u.length / 2);
        // SAFETY: `u.length` bytes = `units` u16 code units.
        let slice = unsafe { std::slice::from_raw_parts(u.buffer, units) };
        let path_str = String::from_utf16_lossy(slice);
        let lower = path_str.to_ascii_lowercase();
        if lower.ends_with(".asi") || lower.contains("\\mods\\") || lower.contains("/mods/") {
            install_for_module(info.dll_base, Path::new(&path_str));
        }
    }

    pub fn install_dll_monitor() {
        let _ = real_u32();
        DLL_NOTIFY_INIT.call_once(|| {
            let ntdll_name: Vec<u16> = "ntdll.dll\0".encode_utf16().collect();
            // SAFETY: ntdll.dll is always loaded in every Windows user-mode process.
            let ntdll = unsafe { GetModuleHandleW(ntdll_name.as_ptr()) };
            if ntdll.is_null() {
                return;
            }
            // SAFETY: resolving documented LdrRegisterDllNotification from ntdll.
            let proc = unsafe { GetProcAddress(ntdll, c"LdrRegisterDllNotification".as_ptr()) };
            if proc.is_null() {
                return;
            }
            type LdrRegisterFn = unsafe extern "system" fn(
                u32,
                unsafe extern "system" fn(u32, *const LdrDllLoadedNotificationData, *mut c_void),
                *mut c_void,
                *mut *mut c_void,
            ) -> i32;
            // SAFETY: calling LdrRegisterDllNotification with matching x64 ABI signature.
            let register: LdrRegisterFn = unsafe { std::mem::transmute(proc) };
            let mut cookie: *mut c_void = null_mut();
            let status = unsafe { register(0, dll_load_callback, null_mut(), &mut cookie) };
            if status >= 0 && !cookie.is_null() {
                DLL_NOTIFY_COOKIE.store(cookie as usize, Ordering::Release);
            }
        });
        install_all_loaded_mods();
    }
}

/// Registers an early `ntdll!LdrRegisterDllNotification` listener so dynamically loaded
/// plugins (including `.asi` files loaded asynchronously by `ViceHook.dll`) have their IAT
/// hotkey gates installed synchronously before `DllMain` runs.
pub fn install_dll_monitor() {
    #[cfg(windows)]
    imp::install_dll_monitor();
}

/// Installs Win32 keyboard/hotkey isolation (`Alt + <key>`) on a loaded mod module's IAT.
pub fn install_for_module(module: *mut std::ffi::c_void, path: &Path) {
    #[cfg(windows)]
    imp::install_for_module(module, path);
    #[cfg(not(windows))]
    let _ = (module, path);
}

/// Scans all loaded modules in the process so mods/ASIs loaded inside another DLL's
/// `DllMain` or worker thread (e.g. `Kerosene.asi` under `ViceHook.dll`) get IAT-hooked too.
pub fn install_all_loaded_mods() {
    #[cfg(windows)]
    imp::install_all_loaded_mods();
}

/// Throttled scan for dynamically/delayed loaded mod plugins during input polling.
pub fn refresh_if_needed() {
    #[cfg(windows)]
    imp::refresh_if_needed();
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mod_hotkeys_require_alt_and_never_accept_f4() {
        for vk in [
            VK_F1,
            VK_F2,
            VK_F3,
            VK_F5,
            VK_F6,
            VK_F7,
            VK_F8,
            VK_F9,
            VK_F10,
            VK_F11,
            VK_F12,
            VK_INSERT,
            VK_DELETE,
            VK_HOME,
            VK_END,
            VK_PRIOR,
            VK_NEXT,
            VK_UP,
            VK_DOWN,
            VK_LEFT,
            VK_RIGHT,
            VK_RETURN,
            VK_BACK,
            VK_OEM_MINUS,
            VK_SUBTRACT,
            VK_Z,
            VK_X,
        ] {
            // Bare presses (including bare F9 / Z / X) must be suppressed for mods.
            assert_eq!(decide_mod_key_state(vk, -32768, false), 0, "vk {vk:#x}");
            // Alt-held presses must pass through to mods.
            assert_eq!(decide_mod_key_state(vk, -32768, true), -32768, "vk {vk:#x}");
        }
        // Alt+F4 and bare F4 are strictly blocked from mod menu toggles (OS reserved).
        assert_eq!(decide_mod_key_state(VK_F4, -32768, false), 0);
        assert_eq!(decide_mod_key_state(VK_F4, -32768, true), 0);
        // VK_MENU / LMENU / RMENU are masked from mods so Alt+<key> activates single-key mod binds.
        assert_eq!(decide_mod_key_state(VK_MENU, -32768, false), 0);
        assert_eq!(decide_mod_key_state(VK_MENU, -32768, true), 0);
        assert_eq!(decide_mod_key_state(VK_LMENU, -32768, true), 0);
        assert_eq!(decide_mod_key_state(VK_RMENU, -32768, true), 0);
    }

    #[test]
    fn os_reserved_combos_are_always_preserved() {
        assert!(is_os_reserved_alt_combo(VK_TAB));
        assert!(is_os_reserved_alt_combo(VK_F4));
        assert!(is_os_reserved_alt_combo(VK_ESCAPE));
        assert!(!is_os_reserved_alt_combo(VK_F7));
        assert!(!is_os_reserved_alt_combo(VK_RETURN));
    }

    #[test]
    fn port_hotkeys_ignore_alt_chords_but_work_without_alt() {
        for vk in [
            VK_F9 as u8,
            VK_F10 as u8,
            VK_F12 as u8,
            VK_F7 as u8,
            VK_F5 as u8,
            VK_F6 as u8,
            VK_F8 as u8,
            VK_INSERT as u8,
            VK_DELETE as u8,
            VK_Z as u8,
            VK_X as u8,
            VK_UP as u8,
            VK_DOWN as u8,
            VK_RETURN as u8,
            VK_BACK as u8,
            VK_OEM_MINUS as u8,
        ] {
            assert!(decide_port_hotkey_allowed(vk, false));
            assert!(!decide_port_hotkey_allowed(vk, true));
        }
        // Non-hotkey gameplay movement keys remain unaffected even with Alt.
        assert!(decide_port_hotkey_allowed(b'W', true));
        assert!(decide_port_hotkey_allowed(b'D', true));
    }

    #[test]
    fn borderless_alt_enter_disabled_when_mods_loaded() {
        assert!(should_allow_borderless_alt_enter(false));
        assert!(!should_allow_borderless_alt_enter(true));
    }

    #[test]
    fn vicehook_callback_gates_bare_keys_and_releases_cleanly() {
        // Bare F7 / F9 / Up / Enter must be suppressed so Kerosene never steals port keys.
        for vk in [VK_F7, VK_F9, VK_F10, VK_UP, VK_DOWN, VK_RETURN, VK_BACK, VK_X, VK_Z] {
            assert!(!should_forward_vicehook_key(vk, false, false, false), "bare down {vk:#x}");
            assert!(!should_forward_vicehook_key(vk, false, true, false), "bare up {vk:#x}");
            // With Alt held, key-down and key-up reach the mod.
            assert!(should_forward_vicehook_key(vk, true, false, false), "alt down {vk:#x}");
            assert!(should_forward_vicehook_key(vk, true, true, true), "alt up {vk:#x}");
            // If user releases Alt before releasing F7, key-up still finishes cleanly without stuck key.
            assert!(should_forward_vicehook_key(vk, false, true, true), "alt released before up {vk:#x}");
        }
        // OS Alt+F4 / Alt+Tab / Alt+Esc / bare F4 never forward.
        assert!(!should_forward_vicehook_key(VK_F4, false, false, false));
        assert!(!should_forward_vicehook_key(VK_F4, true, false, false));
        assert!(!should_forward_vicehook_key(VK_TAB, true, false, false));
        assert!(!should_forward_vicehook_key(VK_ESCAPE, true, false, false));
    }
}
