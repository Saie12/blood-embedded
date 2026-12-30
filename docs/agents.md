# Coding Agent Prompts (`blood-embedded`)

Paste any prompt below directly into **OpenCode**, **Claude Code**, **Codex**, **Cursor**, or **Antigravity**.

## 1. Try & Simulate (No Hardware Needed)

```text
Clone https://github.com/Saie12/blood-embedded, read llms.txt and README.md, check my installed tools with ./tools/blood-embedded doctor, run ./tools/blood-embedded check, ./tools/blood-embedded test, and ./tools/blood-embedded sim. If Blood is missing, install Blood 0.0.27 from https://github.com/anomalyco/blood (or rain-sicken/blood-legacy if my CPU lacks AVX2).
```

## 2. Build & Flash to STM32 NUCLEO-F446RE

```text
In https://github.com/Saie12/blood-embedded, read llms.txt and README.md. Install any missing tools (clang, lld, llvm, stlink, python3). Check my connected board with ./tools/blood-embedded doctor, build button_modes.main with ./tools/blood-embedded build button_modes.main, show llvm-size, and flash it over ST-LINK with ./tools/blood-embedded flash.
```

## 3. Reproduce the 4-Language Size Benchmark

```text
In https://github.com/Saie12/blood-embedded, run ./bench/blink_sos/run_bench.sh and print the full Flash/RAM/instruction-count table comparing Blood, Embedded C (GCC/Clang), Embedded C++, and Embedded Rust (no_std). Note any missing compilers.
```

## 4. Contribute a New Board (e.g. STM32F401RE, G474RE, RP2040, ESP32-C3)

```text
I want to contribute support for <YOUR_BOARD_NAME> to https://github.com/Saie12/blood-embedded. Read llms.txt, CONTRIBUTING.md, and docs/adding-a-board.md first. Using the chip's public reference manual, create pac/<chip>/regs.blood, boards/<board>/board.blood implementing hal/ service contracts (Led, Button, Timer, Uart, Adc), and compiler/rt/<chip>.ld. Zero .c files allowed. Verify with ./tools/blood-embedded check, test, and build, and record exact llvm-size output in README.md.
```

## 5. Contribute a New Example or Driver

```text
I want to contribute a new <EXAMPLE_OR_DRIVER_NAME> to https://github.com/Saie12/blood-embedded. Read llms.txt, CONTRIBUTING.md, and hal/hal.blood first. Build it strictly against hal/ service contracts so it runs in both sim/ and boards/nucleo-f446re/, add a @budget(max_heap_allocs: 0) unit test, and verify with ./tools/blood-embedded check, test, sim, and build.
```
