#![no_std]
#![no_main]

use core::arch::asm;
use core::panic::PanicInfo;
use core::ptr::{read_volatile, write_volatile};

unsafe extern "C" {
    static _estack: u32;
    static mut _sidata: u32;
    static mut _sdata: u32;
    static mut _edata: u32;
    static mut _sbss: u32;
    static mut _ebss: u32;
}

#[panic_handler]
fn panic(_info: &PanicInfo) -> ! {
    loop {
        unsafe { asm!("bkpt #1") };
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn Default_Handler() -> ! {
    loop {
        unsafe { asm!("wfi") };
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn HardFault_Handler() -> ! {
    loop {
        unsafe { asm!("bkpt #0") };
    }
}

// Vector table is linked from the exact same 16-word layout in run_bench.sh.

#[inline(always)]
fn mmio_r(a: u32) -> u32 {
    unsafe { read_volatile(a as *const u32) }
}

#[inline(always)]
fn mmio_w(a: u32, v: u32) {
    unsafe { write_volatile(a as *mut u32, v) }
}

fn delay_ms(ms: u32) {
    let mut o = ms;
    while o > 0 {
        let mut i = 4000u32;
        while i > 0 {
            unsafe { asm!("nop") };
            i -= 1;
        }
        o -= 1;
    }
}

fn sos_step(step: u32) -> (bool, u32) {
    let s = step % 18;
    if s < 6 {
        ((s % 2) == 0, 150)
    } else if s < 12 {
        let on = (s % 2) == 0;
        (on, if on { 450 } else { 150 })
    } else {
        let on = (s % 2) == 0;
        (on, if s == 17 { 900 } else { 150 })
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn Reset_Handler() -> ! {
    unsafe {
        let mut s: *const u32 = &raw const _sidata;
        let mut d: *mut u32 = &raw mut _sdata;
        let ed: *const u32 = &raw const _edata;
        while (d as *const u32) < ed {
            write_volatile(d, read_volatile(s));
            s = s.add(1);
            d = d.add(1);
        }
        let mut b: *mut u32 = &raw mut _sbss;
        let eb: *const u32 = &raw const _ebss;
        while (b as *const u32) < eb {
            write_volatile(b, 0);
            b = b.add(1);
        }
    }
    mmio_w(0x4002_3830, mmio_r(0x4002_3830) | 1);
    mmio_w(0x4002_0000, (mmio_r(0x4002_0000) & !(3 << 10)) | (1 << 10));
    let mut step = 0u32;
    loop {
        let (on, ms) = sos_step(step);
        mmio_w(0x4002_0018, if on { 1 << 5 } else { 1 << 21 });
        delay_ms(ms);
        step = (step + 1) % 18;
    }
}
