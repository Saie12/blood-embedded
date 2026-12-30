; Zero-C bare-metal runtime & Cortex-M4 vector table for blood-embedded.
; Hand-written minimal LLVM IR (no .c files anywhere!).
; LTO inlines all MMIO helpers down to single LDR/STR Thumb-2 instructions.

source_filename = "blood_embedded_rt"
target datalayout = "e-m:e-p:32:32-Fi8-i64:64-v128:64:128-a:0:32-n32-S64"
target triple = "thumbv7em-none-eabihf"

@_estack = external global i8
@_sidata = external global i8
@_sdata  = external global i8
@_edata  = external global i8
@_sbss   = external global i8
@_ebss   = external global i8

declare i8 @blood_embedded_entry()

; Cortex-M4 core vector table placed at 0x08000000 via .isr_vector
@ISR_VECTOR = constant [16 x ptr] [
  ptr @_estack,
  ptr @Reset_Handler,
  ptr @Default_Handler,  ; NMI
  ptr @HardFault_Handler,; HardFault
  ptr @Default_Handler,  ; MemManage
  ptr @Default_Handler,  ; BusFault
  ptr @Default_Handler,  ; UsageFault
  ptr null,              ; Reserved
  ptr null,              ; Reserved
  ptr null,              ; Reserved
  ptr null,              ; Reserved
  ptr @Default_Handler,  ; SVCall
  ptr @Default_Handler,  ; DebugMonitor
  ptr null,              ; Reserved
  ptr @Default_Handler,  ; PendSV
  ptr @Default_Handler   ; SysTick
], section ".isr_vector", align 4

define void @Reset_Handler() noreturn nounwind #0 {
entry:
  br label %data_loop

data_loop:
  %src = phi ptr [ @_sidata, %entry ], [ %src_next, %data_copy ]
  %dst = phi ptr [ @_sdata, %entry ], [ %dst_next, %data_copy ]
  %d_done = icmp uge ptr %dst, @_edata
  br i1 %d_done, label %bss_loop, label %data_copy

data_copy:
  %val = load i32, ptr %src, align 4
  store i32 %val, ptr %dst, align 4
  %src_next = getelementptr i32, ptr %src, i32 1
  %dst_next = getelementptr i32, ptr %dst, i32 1
  br label %data_loop

bss_loop:
  %bp = phi ptr [ @_sbss, %data_loop ], [ %b_next, %bss_zero ]
  %b_done = icmp uge ptr %bp, @_ebss
  br i1 %b_done, label %run_blood, label %bss_zero

bss_zero:
  store i32 0, ptr %bp, align 4
  %b_next = getelementptr i32, ptr %bp, i32 1
  br label %bss_loop

run_blood:
  %_rc = call i8 @blood_embedded_entry()
  br label %hang

hang:
  call void asm sideeffect "wfi", ""() nounwind
  br label %hang
}

define void @Default_Handler() noreturn nounwind #0 {
entry:
  br label %spin
spin:
  call void asm sideeffect "wfi", ""() nounwind
  br label %spin
}

define void @HardFault_Handler() noreturn nounwind #0 {
entry:
  br label %spin
spin:
  call void asm sideeffect "bkpt #0", ""() nounwind
  br label %spin
}

; --- Exact-width volatile MMIO primitives (zero-overhead with LTO) ---

define i32 @mmio_read32(i32 %addr) alwaysinline nounwind #0 {
entry:
  %p = inttoptr i32 %addr to ptr
  %v = load volatile i32, ptr %p, align 4
  ret i32 %v
}

define void @mmio_write32(i32 %addr, i32 %val) alwaysinline nounwind #0 {
entry:
  %p = inttoptr i32 %addr to ptr
  store volatile i32 %val, ptr %p, align 4
  ret void
}

define void @cpu_nop() alwaysinline nounwind #0 {
entry:
  call void asm sideeffect "nop", ""() nounwind
  ret void
}

define void @cpu_wfi() alwaysinline nounwind #0 {
entry:
  call void asm sideeffect "wfi", ""() nounwind
  ret void
}

; --- Minimal bare-metal Blood trap stubs (safe spin, zero libc/OS deps) ---

define hidden void @__blood_trap_assertion_failed(ptr %msg) cold noreturn noinline nounwind #0 {
  br label %spin
spin:
  call void asm sideeffect "bkpt #1", ""() nounwind
  br label %spin
}

define hidden void @__blood_trap_assertion_failed_id(i32 %a, i32 %b) cold noreturn noinline nounwind #0 {
  br label %spin
spin:
  call void asm sideeffect "bkpt #2", ""() nounwind
  br label %spin
}

define hidden void @__blood_trap_integer_overflow(ptr %msg) cold noreturn noinline nounwind #0 {
  br label %spin
spin:
  call void asm sideeffect "bkpt #3", ""() nounwind
  br label %spin
}

define hidden void @__blood_trap_bounds_check(ptr %msg) cold noreturn noinline nounwind #0 {
  br label %spin
spin:
  call void asm sideeffect "bkpt #4", ""() nounwind
  br label %spin
}

define hidden void @__blood_trap_division_by_zero(ptr %msg) cold noreturn noinline nounwind #0 {
  br label %spin
spin:
  call void asm sideeffect "bkpt #5", ""() nounwind
  br label %spin
}

; --- Zero-cost no-op stubs for Wasm FFI host entry/exit guards (eliminated by LTO!) ---

define hidden void @__blood_wasm_host_enter() alwaysinline nounwind #0 {
  ret void
}

define hidden void @__blood_wasm_host_leave() alwaysinline nounwind #0 {
  ret void
}

define hidden void @__blood_trap_integer_overflow_id(i32 %a, i32 %b) cold noreturn noinline nounwind #0 {
  br label %spin
spin:
  call void asm sideeffect "bkpt #6", ""() nounwind
  br label %spin
}

attributes #0 = { nounwind minsize optsize "frame-pointer"="none" }
