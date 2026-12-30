# Roadmap

## v0.1 (Now) — Zero-C Bare-Metal Proof on NUCLEO-F446RE
- [x] Pure Blood `hal/` service contracts (`Led`, `Button`, `Timer`, `Uart`, `Adc`)
- [x] `pac/stm32f446/` register constants (RM0390)
- [x] Laptop Blood simulator (`sim/terminal_board.blood`)
- [x] Zero-C LLVM IR retargeter (`compiler/ir_pipeline/retarget_cm4.py` + `cortex_m4_rt.ll`)
- [x] 4 dual-target examples (`blink_sos`, `button_modes`, `uart_console`, `temp_monitor`)
- [x] Physical flash & verification on NUCLEO-F446RE (all 4 examples verified live!)

## v0.2 — Broader Hardware & Ecosystem
- [ ] Optional SRAM bump allocator adapter using Blood's `compiler/llvm/runtime/freestanding.blood`
- [ ] Interrupt-driven SysTick + UART ring buffer
- [ ] Arduino Uno R3 (`ATmega328P`, AVR) pure-logic demo
- [ ] More STM32 Nucleo families (`F401RE`, `G474RE`, `L476RG`, `H743ZI`)
- [ ] Wokwi simulation templates (`diagram.json` + `.elf`)

## v0.3 — Upstream Native Blood MCU Support (RFC to `anomalyco/blood`)
- [ ] Propose native `thumbv7em-none-eabihf` & `riscv32imac-unknown-none-elf` rows in `compiler/codegen/target_profile.blood`
- [ ] Propose `BareMetalPageSource` in `compiler/llvm/runtime/freestanding.blood`
- [ ] Propose public `std.mmio` exposing existing `BirOp.VolatileLoad` / `VolatileStore`

## Companion Projects (Separate Repos)
- **`c-to-blood`:** Agent-assisted Embedded C → Blood migration CLI targeting `blood-embedded`'s `hal/`
- **`blood-to-c`:** Readable Blood → C / Arduino `.ino` transpiler for Tinkercad & classrooms
