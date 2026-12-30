# Cortex-M4F Size Benchmark (`blink_sos`)

Reproducible Flash, RAM, and Thumb-2 instruction count comparison on **STM32F446RET6** (`thumbv7em-none-eabihf`, 512 KB Flash, 128 KB SRAM). Every implementation shares the same `compiler/rt/stm32f446.ld` linker script and 16-word vector table, implements the same 18-step SOS pattern and 4,000-iteration delay loop, and was **flashed and byte-exact readback verified on real STM32F446RET6 silicon** over ST-LINK/V2-1.

## Measured & Hardware-Verified Results (2026-12-30)

| Target | Source | Flash (`.text`) | RAM | Instructions | STM32F446 Readback |
|---|---|---:|---:|---:|---|
| Embedded C (`arm-none-eabi-gcc -Os -flto`) | [`blink_sos.c`](blink_sos.c) | 236 B | 0 B | 65 | `236 / 236` B matched |
| **Blood (`blood-embedded --opt s`)** | [`../../examples/blink_sos.blood`](../../examples/blink_sos.blood) | **248 B** | **0 B** | **73** | **`248 / 248` B matched** |
| Embedded C (`clang -Oz`) | [`blink_sos.c`](blink_sos.c) | 252 B | 0 B | 76 | `252 / 252` B matched |
| Embedded C++ (`clang++ -Oz -fno-exceptions -fno-rtti`) | [`blink_sos.cpp`](blink_sos.cpp) | 256 B | 0 B | 77 | `256 / 256` B matched |
| Embedded Rust (`no_std -Oz`, `panic=abort`) | [`blink_sos.rs`](blink_sos.rs) | 264 B | 0 B | 81 | `264 / 264` B matched |

## Reproduce & Flash Locally

```bash
# Measure all 5 targets
./bench/blink_sos/run_bench.sh

# Keep compiled .bin files under bench/blink_sos/out/ to flash any of them
./bench/blink_sos/run_bench.sh --keep
st-flash --reset write bench/blink_sos/out/c_gcc.bin 0x08000000
```

## Notes

- All images keep the full 64-byte ARM Cortex-M4F vector table plus `.data` copy and `.bss` zero startup loops in `Reset_Handler`.
- Inlining Blood's top-level `main()` into `Reset_Handler` and adding `@overflow(wrap)` on the bounded `0..17` counter brought `blink_sos` from 380 B down to **248 B** (`73` instructions).
- This compares minimal zero-heap logic with no allocator, formatting, or RTOS linked. Real-world firmware sizes grow in every language once drivers, formatting, or heap allocation are added.
