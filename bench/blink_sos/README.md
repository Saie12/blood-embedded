# Cortex-M4F Most-Optimized Size Benchmark (`blink_sos`)

Reproducible Flash, RAM, and Thumb-2 instruction count comparison on **STM32F446RET6** (`thumbv7em-none-eabihf`, 512 KB Flash, 128 KB SRAM). Every implementation shares the exact same `compiler/rt/stm32f446.ld` linker script and 16-word vector table, implements the identical 18-step SOS pattern and 4,000-iteration delay loop, and was **flashed and byte-exact readback verified on real STM32F446RET6 silicon** over ST-LINK/V2-1.

## Measured & Hardware-Verified Results (2026-12-30)

| Target | Source | Flash (`.text`) | RAM | Instructions | STM32F446 Readback |
|---|---|---:|---:|---:|---|
| Embedded C (`arm-none-eabi-gcc -Os -flto`) | [`blink_sos.c`](blink_sos.c) | **236 B** | 0 B | 65 | `236 / 236` B matched |
| Embedded C (`clang -Oz`) | [`blink_sos.c`](blink_sos.c) | **252 B** | 0 B | 76 | `252 / 252` B matched |
| Embedded C++ (`clang++ -Oz -fno-exceptions -fno-rtti`) | [`blink_sos.cpp`](blink_sos.cpp) | **256 B** | 0 B | 77 | `256 / 256` B matched |
| Embedded Rust (`no_std -Oz`, `panic=abort`) | [`blink_sos.rs`](blink_sos.rs) | **264 B** | 0 B | 81 | `264 / 264` B matched |
| **Blood (`blood-embedded --opt s`)** | [`../../examples/blink_sos.blood`](../../examples/blink_sos.blood) | **284 B** | 0 B | 82 | `284 / 284` B matched |

## Reproduce & Flash Yourself

```bash
# Measure all 5 targets
./bench/blink_sos/run_bench.sh

# Keep compiled .bin files under bench/blink_sos/out/ to flash any of them
./bench/blink_sos/run_bench.sh --keep
st-flash --reset write bench/blink_sos/out/c_gcc.bin 0x08000000
```

## Notes

- For `blink_sos`, `--opt s` produces **284 B** (`82` insns) vs `--opt z` at **292 B** (`86` insns). On larger Blood examples (`button_modes`, `temp_monitor`), `--opt z` wins substantially (`688 B` and `1,504 B`).
- This measures minimal zero-heap logic with no allocator, formatting, or RTOS linked. Real-world firmware sizes grow in every language once drivers, formatting, or heap allocation are added.
