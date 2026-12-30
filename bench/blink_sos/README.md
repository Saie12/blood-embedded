# Cortex-M4F Size Benchmark: `blink_sos`

Reproducible Flash, RAM, and Thumb-2 instruction count comparison on **STM32F446RET6** (`thumbv7em-none-eabihf`, 512 KB Flash, 128 KB SRAM). Every entry implements the same 18-step `sos_step` pattern and 4,000-iteration `delay_ms` loop and shares the **exact same** `compiler/rt/stm32f446.ld` linker script and 16-word vector table.

## Measured Results (2026-12-30, Fedora 44 x86_64)

| Target | Flash (`.text`) | RAM | Instructions | Verification Status |
|---|---:|---:|---:|---|
| Embedded C (`arm-none-eabi-gcc -Os`) | 244 B | 0 B | 68 | Compiled & measured |
| Embedded C (`clang -Oz`) | 256 B | 0 B | 77 | Compiled & measured |
| Embedded Rust (`no_std -Oz`, `panic=abort`) | 264 B | 0 B | 81 | Compiled & measured |
| **Blood (`blood-embedded`, `-Os`)** | **284 B** | **0 B** | **82** | **Compiled, flashed & run on NUCLEO-F446RE** |
| Embedded Rust (`no_std -Os`, `panic=abort`) | 300 B | 0 B | 83 | Compiled & measured |
| Embedded C (`clang -Os`) | 308 B | 0 B | 85 | Compiled & measured |
| Embedded C++ (`clang++ -Os -fno-exceptions -fno-rtti`) | 308 B | 0 B | 85 | Compiled & measured |

## Notes & Limitations

- Only the Blood binary was flashed and run on the physical NUCLEO-F446RE in this benchmark pass; the C, C++, and Rust baselines were compiled and measured with the same linker script for size comparison. (PRs verifying hardware runs for all four baselines are very welcome!)
- This measures minimal zero-heap logic with no allocator, formatting, or RTOS linked. Real-world firmware sizes grow in every language once drivers, formatting, or heap allocation are added.
- **Reproduce locally:**
  ```bash
  ./bench/blink_sos/run_bench.sh
  ```
