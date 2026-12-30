# Cortex-M4F Size Benchmark: `blink_sos`

Apples-to-apples Flash, RAM, and Thumb-2 instruction count comparison on **STM32F446RET6** (`thumbv7em-none-eabihf`, 512 KB Flash, 128 KB SRAM). Every entry shares the **exact same** `compiler/rt/stm32f446.ld` linker script, 16-word vector table, `RCC_AHB1ENR` + `GPIOA_MODER` + `GPIOA_BSRR` register writes, 18-step `sos_step` logic, and 4,000-iteration `delay_ms` loop.

## Measured Results (2026-12-30, Fedora 44 x86_64)

| Target | Flash (`.text`) | RAM (`.data`+`.bss`) | Instructions | % of 512 KB Flash |
|---|---:|---:|---:|---:|
| **Embedded C** (`arm-none-eabi-gcc -Os`) | **244 B** | **0 B** | **68** | 0.047% |
| **Embedded C** (`clang -Oz`) | **256 B** | **0 B** | **77** | 0.049% |
| **Embedded Rust** (`no_std -Oz`, `panic=abort`) | **264 B** | **0 B** | **81** | 0.050% |
| **Blood (`blood-embedded`, `-Os`)** | **284 B** | **0 B** | **82** | **0.054%** |
| **Embedded Rust** (`no_std -Os`, `panic=abort`) | **300 B** | **0 B** | **83** | 0.057% |
| **Embedded C** (`clang -Os`) | **308 B** | **0 B** | **85** | 0.059% |
| **Embedded C++** (`clang++ -Os -fno-exceptions -fno-rtti`) | **308 B** | **0 B** | **85** | 0.059% |

## Honest Caveats

- This measures **zero-heap, bare-metal logic** with no allocator, formatting, or RTOS linked.
- `blood-embedded` runs **unmodified Blood `0.0.27`** application code retargeted via `compiler/ir_pipeline/retarget_cm4.py` and `compiler/rt/cortex_m4_rt.ll` (with `minsize optsize` on `Reset_Handler`). Blood does **not** yet natively ship Cortex-M targets upstream.
- Typical real-world Rust `no_std` apps that include `cortex-m-rt` and panic formatting are larger than a hand-written minimal vector table; likewise, Blood apps that use heap/string formatting will grow once a freestanding SRAM allocator is linked.
- **Reproduce yourself:**
  ```bash
  ./bench/blink_sos/run_bench.sh
  ```
