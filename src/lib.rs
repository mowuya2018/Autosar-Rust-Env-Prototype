#![no_std]
#![allow(static_mut_refs)]

use core::panic::PanicInfo;

// =============================================================================
// 1. Pure Rust Domain (不变)
// =============================================================================

#[derive(Debug, Clone, Copy, PartialEq)]
pub enum WindowState {
    Stopped,
    MovingUp,
    MovingDown,
}

pub struct WindowControl {
    position: u8,
    target: u8,
    state: WindowState,
}

impl WindowControl {
    pub const fn new() -> Self {
        Self {
            position: 0,
            target: 0,
            state: WindowState::Stopped,
        }
    }

    pub fn set_target(&mut self, target: u8) {
        let safe_target = if target > 100 { 100 } else { target };
        self.target = safe_target;
    }

    pub fn get_position(&self) -> u8 {
        self.position
    }

    pub fn step_10ms(&mut self) {
        if self.position < self.target {
            self.state = WindowState::MovingUp;
            self.position += 1;
        } else if self.position > self.target {
            self.state = WindowState::MovingDown;
            self.position -= 1;
        } else {
            self.state = WindowState::Stopped;
        }

        if self.position == 100 {
            self.target = 80;
        }
    }
}

// =============================================================================
// 2. Global State (static mut — 简单但 unsafe)
//    下一篇将用 Mutex<RefCell> 替换，实现零 unsafe 的安全适配器模式
// =============================================================================

static mut WINDOW_INSTANCE: WindowControl = WindowControl::new();

// =============================================================================
// 3. C-Shim Layer (Adapter / Glue Code)
// =============================================================================

#[panic_handler]
fn panic(_info: &PanicInfo) -> ! {
    loop {}
}

#[no_mangle]
pub extern "C" fn WindowControl_SetTarget(target: u8) {
    // SAFETY: 单核裸机环境，无并发访问。下一篇将用安全的 Mutex<RefCell> 模式替换。
    unsafe { WINDOW_INSTANCE.set_target(target) }
}

#[no_mangle]
pub extern "C" fn WindowControl_GetPosition() -> u8 {
    unsafe { WINDOW_INSTANCE.get_position() }
}

#[no_mangle]
pub extern "C" fn Runnable_WindowControl_Step() {
    unsafe { WINDOW_INSTANCE.step_10ms() }
}
