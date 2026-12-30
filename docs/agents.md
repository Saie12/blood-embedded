# Coding Agent Prompts (`blood-embedded`)

Paste any prompt below directly into **OpenCode**, **Claude Code**, **Codex**, **Cursor**, or **Antigravity**. Works across **Linux**, **macOS**, and **Windows**.

## 1. Set Up & Simulate (No Hardware Needed)

```text
Clone https://github.com/Saie12/blood-embedded, read llms.txt and README.md, detect my OS (Linux Fedora/Ubuntu/Arch, macOS, or Windows), and install any missing tools for my platform (Blood 0.0.27 from anomalyco/blood — or rain-sicken/blood-legacy with BLOOD_CPU=generic if my Linux x86-64 CPU lacks AVX2 — plus clang, lld, llvm, and python3). Then run ./tools/blood-embedded doctor, check, test, and sim (or run python compiler/ir_pipeline/retarget_cm4.py on Windows).
```

## 2. Build & Flash to STM32 NUCLEO-F446RE

```text
In https://github.com/Saie12/blood-embedded, read llms.txt and README.md. Detect my OS and install any missing tools (clang, lld, llvm, stlink or openocd, python3). Check my connected NUCLEO-F446RE with ./tools/blood-embedded doctor, build button_modes.main --opt z, print llvm-size, and flash it over ST-LINK with ./tools/blood-embedded flash (or tell me the NOD_F446RE drag-and-drop path if flashing tools aren't installed).
```

## 3. Reproduce the 4-Language Size Benchmark

```text
In https://github.com/Saie12/blood-embedded, run ./bench/blink_sos/run_bench.sh and print the Flash, RAM, and instruction-count table comparing Blood, Embedded C (GCC/Clang), Embedded C++, and Embedded Rust (no_std). Note any missing compilers for my platform.
```

## 4. Contribute a New Board (e.g. STM32F401RE, G474RE, RP2040, ESP32-C3)

```text
I want to contribute support for <YOUR_BOARD_NAME> to https://github.com/Saie12/blood-embedded. Read llms.txt, CONTRIBUTING.md, and docs/adding-a-board.md first. Using the chip's public reference manual, create pac/<chip>/regs.blood, boards/<board>/board.blood implementing hal/ service contracts (Led, Button, Timer, Uart, Adc), and compiler/rt/<chip>.ld. Verify with check, test, and build, and record clearly whether you tested on physical hardware, QEMU, or simulator only.
```

## 5. Contribute a New Example or Driver

```text
I want to contribute <EXAMPLE_OR_DRIVER_NAME> to https://github.com/Saie12/blood-embedded. Read llms.txt, CONTRIBUTING.md, and hal/hal.blood first. Target hal/ service contracts so it runs in both sim/ and boards/nucleo-f446re/, add a @budget(max_heap_allocs: 0) unit test, and verify with check, test, sim, and build.
```
