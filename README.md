<div align="center">

# 🩸 blood-embedded

**Exploring the [Blood](https://github.com/anomalyco/blood) programming language on space-constrained microcontrollers.**

[![License: MIT](https://img.shields.io/badge/License-MIT-3f3f46.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/Saie12/blood-embedded?color=52525b&label=Release)](https://github.com/Saie12/blood-embedded/releases)
[![Blood](https://img.shields.io/badge/Blood-0.0.27-52525b.svg)](https://github.com/anomalyco/blood)
[![Hardware](https://img.shields.io/badge/Verified-STM32%20NUCLEO--F446RE-3f3f46.svg)](#hardware-verification)
[![Docs](https://img.shields.io/badge/Docs-Website-27272a.svg)](https://saie12.github.io/blood-embedded/)
[![CI](https://github.com/Saie12/blood-embedded/actions/workflows/ci.yml/badge.svg)](https://github.com/Saie12/blood-embedded/actions/workflows/ci.yml)

[Docs Website](https://saie12.github.io/blood-embedded/) · [Quick Start](#-quick-start) · [Benchmarks](#-size-comparison-stm32f446re) · [Agent Prompts](#-paste-into-your-coding-agent) · [Contributing](#-contributing)

</div>

---

> **Note:** `blood-embedded` is an **early experimental project**, not a replacement for Embedded C or Embedded Rust. Blood (`0.0.27`) is pre-alpha, its cryptography/TLS are unaudited, and it is **not certified** for MISRA, automotive (ISO 26262), medical (IEC 62304), or aerospace (DO-178C) use. It is an independent community repo — see [NOTICE.md](NOTICE.md).

## 🤔 Why Try Blood on Microcontrollers?

Embedded C has 30+ years of battle-tested drivers, HALs, and certifications — and isn't going anywhere. So why build this?

- **Fast companion workflow with AI agents:** Blood checks edits in a fraction of a second (`blood check`) and lets you declare hardware access explicitly (`needs { Led, Uart }`). That makes it easy for developers and AI agents to prototype, test, and swap real hardware for a simulator without touching a board.
- **Honest curiosity:** Can a young, AI-friendly systems language produce small, predictable code on tight 32-bit flash budgets? We tested it on a real **STM32 NUCLEO-F446RE** to find out with real numbers instead of guesses.
- **Write once, test on your laptop, run on silicon:** Every example targets `hal/` service contracts. Swap `SimLed`/`SimUart` for `NucleoLed`/`NucleoUart` to go from laptop tests to real hardware.

## 🔍 How This Repo Works (Transparently)

- **App, HAL, register maps, board layers, simulator, and examples** are written in unmodified **Blood `0.0.27`**.
- Because upstream Blood does not yet natively ship ARM Cortex-M targets, a small build script (`compiler/ir_pipeline/retarget_cm4.py`) takes Blood's freestanding 32-bit LLVM IR (`--target wasm32-unknown-unknown --emit ir`), retargets it to `thumbv7em-none-eabihf`, and links it with a minimal LLVM IR runtime (`compiler/rt/cortex_m4_rt.ll`) and linker script (`compiler/rt/stm32f446.ld`) via `ld.lld`.

---

## 🚀 Quick Start

### 1. Try in the Simulator (No Board Required)

```bash
git clone https://github.com/Saie12/blood-embedded.git
cd blood-embedded
./tools/blood-embedded doctor
./tools/blood-embedded check
./tools/blood-embedded test
./tools/blood-embedded sim
```

### 2. Build & Flash to STM32 NUCLEO-F446RE

Every NUCLEO-F446RE includes a built-in **ST-LINK/V2-1** programmer and USB serial port over one Mini-USB cable:

```bash
./tools/blood-embedded build button_modes.main
./tools/blood-embedded size
./tools/blood-embedded asm
./tools/blood-embedded flash
```

For interactive serial examples (`uart_console.main`, `temp_monitor.main`):
```bash
./tools/blood-embedded monitor
```

*(You can also drag-and-drop `firmware.bin` onto the mounted `NOD_F446RE` drive, or load `firmware.elf` directly in [Wokwi](docs/wokwi.md).)*

---

## 📟 Hardware Verification

All four examples were built, flashed over ST-LINK/V2-1 (`~0.44 s`), and checked on a physical **STM32 NUCLEO-F446RE** (`STM32F446RET6`, 512 KB Flash, 128 KB SRAM):

| Example | Entry | Flash (`.text`) | RAM | Tested On |
|---|---|---:|---:|---|
| `blink_sos` | `blink_sos.main` | **284 B** | **0 B** | Real NUCLEO-F446RE (SOS Morse on `LD2`/`PA5`) |
| `button_modes` | `button_modes.main` | **856 B** | **0 B** | Real NUCLEO-F446RE (6 modes, 20 ms debounced `B1`/`PC13`) |
| `temp_monitor` | `temp_monitor.main` | **1,804 B** | **0 B** | Real NUCLEO-F446RE (`ADC1_IN18` → `/dev/ttyACM0`: `ADC=947  DIE_TEMP=26.0 C`, `ADC=945  DIE_TEMP=25.0 C`) |
| `uart_console` | `uart_console.main` | **2,208 B** | **0 B** | Real NUCLEO-F446RE (`USART2` 115200 8N1: `?` → help, `1` → `LD2=ON`) |

---

## 📊 Size Comparison (`STM32F446RE` `blink_sos`)

Each target below implements the same `blink_sos` logic and shares the exact same `compiler/rt/stm32f446.ld` linker script and 16-word Cortex-M4F vector table ([full methodology & scripts](bench/blink_sos/README.md)):

| Target | Flash (`.text`) | RAM | Insns | Status |
|---|---:|---:|---:|---|
| Embedded C (`arm-none-eabi-gcc -Os`) | 244 B | 0 B | 68 | Compiled & measured |
| Embedded C (`clang -Oz`) | 256 B | 0 B | 77 | Compiled & measured |
| Embedded Rust (`no_std -Oz`, `panic=abort`) | 264 B | 0 B | 81 | Compiled & measured |
| **Blood (`blood-embedded`, `-Os`)** | **284 B** | **0 B** | **82** | **Compiled, flashed & run on silicon** |
| Embedded Rust (`no_std -Os`, `panic=abort`) | 300 B | 0 B | 83 | Compiled & measured |
| Embedded C (`clang -Os`) | 308 B | 0 B | 85 | Compiled & measured |
| Embedded C++ (`clang++ -Os -fno-exceptions -fno-rtti`) | 308 B | 0 B | 85 | Compiled & measured |

> **Honest note:** Only the Blood binary above has been flashed & run on the physical board in this benchmark run — the C, C++, and Rust baselines were compiled and measured on the same linker script for fair size comparison. Reproduce locally with `./bench/blink_sos/run_bench.sh`. Also, this compares minimal zero-heap logic; adding allocators, formatting, or vendor drivers increases binary size in every language.

---

## 🤖 Paste Into Your Coding Agent

Works with **OpenCode**, **Claude Code**, **Codex**, **Cursor**, or **Antigravity**. More prompts in **[docs/agents.md](docs/agents.md)** · Machine-readable summary: **[llms.txt](llms.txt)**.

**Try & simulate (no board required):**
```text
Clone https://github.com/Saie12/blood-embedded, read llms.txt and README.md, run ./tools/blood-embedded doctor, check, test, and sim. If Blood is missing, install Blood 0.0.27 from https://github.com/anomalyco/blood (or rain-sicken/blood-legacy if my CPU lacks AVX2).
```

**Contribute a new board (`boards/<your-board>/`):**
```text
I want to contribute support for <YOUR_BOARD_NAME> to https://github.com/Saie12/blood-embedded. Read llms.txt, CONTRIBUTING.md, and docs/adding-a-board.md first. Using the chip's public reference manual, create pac/<chip>/regs.blood, boards/<board>/board.blood implementing hal/ services, and compiler/rt/<chip>.ld. Verify with ./tools/blood-embedded check, test, and build, and note clearly whether you tested on hardware, QEMU, or simulator only.
```

---

## 🗂️ Repository Layout

```text
blood-embedded/
├── hal/                     # Blood `service` contracts (Led, Button, Timer, Uart, Adc)
├── pac/stm32f446/           # STM32F446RET6 register constants (RM0390)
├── boards/nucleo-f446re/    # NUCLEO-F446RE board layers (`NucleoLed`, `NucleoUart`, ...)
├── sim/                     # Laptop terminal simulator (zero hardware needed)
├── examples/                # blink_sos, button_modes, uart_console, temp_monitor
├── bench/blink_sos/         # Reproducible Blood / C / C++ / Rust size benchmark
├── compiler/
│   ├── rt/                  # Minimal Cortex-M4F LLVM IR runtime & linker script
│   └── ir_pipeline/         # `retarget_cm4.py` (Blood 32-bit IR -> thumbv7em-none-eabihf)
├── site/                    # Neutral light/dark HTML docs website (GitHub Pages)
├── tools/blood-embedded     # Unified CLI (doctor, check, test, sim, build, size, asm, flash, monitor)
├── docs/                    # agents.md, adding-a-board.md, roadmap.md, wokwi.md
└── llms.txt                 # Machine-readable guide for AI agents
```

---

## 🤝 Contributing

New boards, peripheral maps, drivers, examples, QEMU setups, and docs are all welcome!
- Read **[CONTRIBUTING.md](CONTRIBUTING.md)** and **[docs/adding-a-board.md](docs/adding-a-board.md)**.
- Check **[docs/roadmap.md](docs/roadmap.md)** for good first ideas (more STM32 Nucleo boards, Arduino Uno R3 experiments, SRAM allocator adapter, Wokwi `diagram.json` templates, hardware benchmark runs for C/C++/Rust).
- Be clear in PRs whether your change was tested on physical hardware, QEMU, or the host simulator.

## 📄 License & Attribution

Released under the **[MIT License](LICENSE)**. See **[NOTICE.md](NOTICE.md)** for trademark disclaimers and credit to [`nskier/blood-esp`](https://github.com/nskier/blood-esp) and [`anomalyco/blood`](https://github.com/anomalyco/blood).
