<div align="center">

# 🩸 blood-embedded

**Exploring the [Blood](https://github.com/anomalyco/blood) programming language on space-constrained microcontrollers.**

[![Written in Blood](https://awesome-blood.com/badges/written-in-blood.svg)](https://awesome-blood.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-3f3f46.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/Saie12/blood-embedded?color=52525b&label=Release)](https://github.com/Saie12/blood-embedded/releases)
[![Blood](https://img.shields.io/badge/Blood-0.0.27-52525b.svg)](https://github.com/anomalyco/blood)
[![Hardware](https://img.shields.io/badge/Verified-STM32%20NUCLEO--F446RE-3f3f46.svg)](#hardware-verification)
[![Docs](https://img.shields.io/badge/Docs-Website-27272a.svg)](https://saie12.github.io/blood-embedded/)
[![CI](https://github.com/Saie12/blood-embedded/actions/workflows/ci.yml/badge.svg)](https://github.com/Saie12/blood-embedded/actions/workflows/ci.yml)

[Docs Website](https://saie12.github.io/blood-embedded/) · [Install](#-install--prerequisites) · [Quick Start](#-quick-start) · [Benchmarks](#-size-comparison-stm32f446re) · [Agent Prompts](#-paste-into-your-coding-agent) · [Contributing](#-contributing)

</div>

---

> **Note:** `blood-embedded` is an **experimental community project**, not a replacement for Embedded C or Embedded Rust. Blood (`0.0.27`) is pre-alpha, its cryptography/TLS are unaudited, and it is **not certified** for MISRA, automotive (ISO 26262), medical (IEC 62304), or aerospace (DO-178C). See [NOTICE.md](NOTICE.md).

## 🤔 Why Try Blood on Microcontrollers?

Embedded C has 30+ years of battle-tested drivers and tooling — this repo isn't trying to replace it. Instead, we explore two practical questions:

1. **Can Blood work as a fast companion with AI agents?** Blood re-checks edits in a fraction of a second (`blood check`) and declares hardware access explicitly (`needs { Led, Uart }`), making it easy to prototype, test, and swap simulators for hardware.
2. **How small is Blood on real Cortex-M4F flash?** We compiled Blood alongside **Embedded C**, **Embedded C++**, and **Embedded Rust**, and **flashed and readback-verified all four** on a physical **STM32 NUCLEO-F446RE**.

---

## 🧭 How It Works

```mermaid
flowchart LR
    A["Firmware Example<br/>(examples/*.blood)"] --> B["HAL Services<br/>(hal/hal.blood)"]
    B --> C["Host Simulator<br/>(sim/terminal_board.blood)"]
    B --> D["NUCLEO-F446RE Layers<br/>(boards/ + pac/)"]
    C --> E["blood test / blood run<br/>(Laptop, no hardware)"]
    D --> F["Blood 32-bit IR<br/>(--emit ir)"]
    F --> G["retarget_cm4.py +<br/>cortex_m4_rt.ll + stm32f446.ld"]
    G --> H["firmware.elf / .bin<br/>(ST-LINK USB)"]
```

- **App, HAL, PAC, board layers, simulator, and examples** are written in unmodified **Blood `0.0.27`**.
- **Target lowering** currently uses `compiler/ir_pipeline/retarget_cm4.py` and a minimal LLVM IR runtime (`compiler/rt/cortex_m4_rt.ll`) because upstream Blood does not yet natively ship ARM Cortex-M targets (tracked in [`anomalyco/blood#12207`](https://github.com/anomalyco/blood/issues/12207)).

---

## 📊 Size Comparison (`STM32F446RE` `blink_sos`)

Every implementation below runs the same 18-step SOS Morse pattern and 4,000-iteration delay loop, shares the same `compiler/rt/stm32f446.ld` linker script and 16-word Cortex-M4F vector table, and was **flashed and byte-exact readback verified on real STM32F446RET6 silicon**:

| Language & Flags | Source Code | Flash (`.text`) | RAM | Insns | Hardware Readback |
|---|---|---:|---:|---:|---|
| Embedded C (`arm-none-eabi-gcc -Os -flto`) | [`bench/blink_sos/blink_sos.c`](bench/blink_sos/blink_sos.c) | 236 B | 0 B | 65 | ✅ `236 / 236` B |
| **Blood (`blood-embedded --opt s`)** | [`examples/blink_sos.blood`](examples/blink_sos.blood) | **248 B** | **0 B** | **73** | ✅ **`248 / 248` B** |
| Embedded C (`clang -Oz`) | [`bench/blink_sos/blink_sos.c`](bench/blink_sos/blink_sos.c) | 252 B | 0 B | 76 | ✅ `252 / 252` B |
| Embedded C++ (`clang++ -Oz -fno-exceptions -fno-rtti`) | [`bench/blink_sos/blink_sos.cpp`](bench/blink_sos/blink_sos.cpp) | 256 B | 0 B | 77 | ✅ `256 / 256` B |
| Embedded Rust (`no_std -Oz`, `panic=abort`) | [`bench/blink_sos/blink_sos.rs`](bench/blink_sos/blink_sos.rs) | 264 B | 0 B | 81 | ✅ `264 / 264` B |

> **Reproduce locally:** `./bench/blink_sos/run_bench.sh` (pass `--keep` to save `.bin` files for flashing). Full notes in [bench/blink_sos/README.md](bench/blink_sos/README.md). These are minimal zero-heap images; larger apps grow in every language as formatting, drivers, or allocators are added.

---

## 📟 Hardware Verification (`STM32 NUCLEO-F446RE`)

All four Blood examples run on the laptop simulator **and** on physical STM32F446RET6 silicon (512 KB Flash, 128 KB SRAM) over a single Mini-USB cable (built-in **ST-LINK/V2-1**):

| Example | Entry | Flag | Flash (`.text`) | RAM | Hardware Check |
|---|---|---:|---:|---:|---|
| `blink_sos` | `blink_sos.main` | `--opt s` | **248 B** | 0 B | SOS Morse on `LD2` (`PA5`) |
| `button_modes` | `button_modes.main` | `--opt z` | **644 B** | 0 B | 6 distinct modes, 20 ms debounced `B1` (`PC13`) |
| `temp_monitor` | `temp_monitor.main` | `--opt z` | **1,408 B** | 0 B | Live `ADC1_IN18` over `/dev/ttyACM0`: `ADC=947  DIE_TEMP=26.0 C` |
| `uart_console` | `uart_console.main` | `--opt s` | **2,340 B** | 0 B | Bidirectional `USART2` 115200 8N1 (`?` → help, `1` → `LD2=ON`) |

---

## 🛠️ Install & Prerequisites

Install **Blood `0.0.27`** ([`anomalyco/blood`](https://github.com/anomalyco/blood) — or [`rain-sicken/blood-legacy`](https://github.com/rain-sicken/blood-legacy) on pre-AVX2 Linux x86-64 CPUs with `export BLOOD_CPU=generic`), **Python 3**, and the LLVM/STM32 tools for your OS:

| Platform | Command |
|---|---|
| **Linux — Fedora** | `sudo dnf install clang lld llvm arm-none-eabi-gcc-cs openocd stlink python3` |
| **Linux — Ubuntu / Debian** | `sudo apt install clang lld llvm gcc-arm-none-eabi openocd stlink-tools python3` |
| **Linux — Arch** | `sudo pacman -S clang lld llvm arm-none-eabi-gcc openocd stlink python` |
| **macOS (Apple Silicon)** | `brew install llvm lld arm-none-eabi-gcc open-ocd stlink python3` *(add Homebrew LLVM to `PATH`)* |
| **Windows 10/11** | Install LLVM (`winget install LLVM.LLVM`), Python (`winget install Python.Python.3.12`), and optionally `stlink` / `openocd` — or drag-and-drop `firmware.bin` onto the `NOD_F446RE` drive. *(Blood Windows support is experimental; see [`windows-bootstrap.md`](https://github.com/anomalyco/blood/blob/dev/docs/windows-bootstrap.md).)* |

---

## 🚀 Quick Start

```bash
# 1. Clone and check tools
git clone https://github.com/Saie12/blood-embedded.git
cd blood-embedded
./tools/blood-embedded doctor

# 2. Check, test, and run the laptop simulator directly with Blood (no board needed!)
#    Entry point: main.blood (blood_embedded.main) · Hardware example: examples/blink_sos.blood
blood check
blood test
blood run
#    Or via the wrapper script:
./tools/blood-embedded check
./tools/blood-embedded test
./tools/blood-embedded sim

# 3. Build for STM32 NUCLEO-F446RE
./tools/blood-embedded build button_modes.main --opt z
./tools/blood-embedded size
./tools/blood-embedded asm

# 4. Flash over built-in ST-LINK USB (~0.44 s)
./tools/blood-embedded flash

# 5. For serial examples (uart_console.main / temp_monitor.main):
./tools/blood-embedded monitor
```

*(Entry point: [`main.blood`](main.blood) · examples: [`blink_sos.blood`](examples/blink_sos.blood), [`button_modes.blood`](examples/button_modes.blood), [`temp_monitor.blood`](examples/temp_monitor.blood), [`uart_console.blood`](examples/uart_console.blood). Also supports drag-and-drop onto `NOD_F446RE` and direct `.elf` upload in [Wokwi](docs/wokwi.md). On Windows, run `python compiler/ir_pipeline/retarget_cm4.py button_modes.main` directly or use WSL/Git Bash.)*

---

## 🤖 Paste Into Your Coding Agent

Works with **OpenCode**, **Claude Code**, **Codex**, **Cursor**, or **Antigravity**. More prompts in **[docs/agents.md](docs/agents.md)** · Machine-readable summary: **[llms.txt](llms.txt)**.

**Set up & simulate (Linux / macOS / Windows, no board required):**
```text
Clone https://github.com/Saie12/blood-embedded, read llms.txt and README.md, detect my OS (Linux, macOS, or Windows), check/install any missing tools for my platform (Blood 0.0.27, clang, lld, llvm, python3; use rain-sicken/blood-legacy and BLOOD_CPU=generic if my Linux CPU lacks AVX2), then run ./tools/blood-embedded doctor, check, test, and sim.
```

**Contribute a new board (`boards/<your-board>/`):**
```text
I want to contribute support for <YOUR_BOARD_NAME> to https://github.com/Saie12/blood-embedded. Read llms.txt, CONTRIBUTING.md, and docs/adding-a-board.md first. Using the chip's public reference manual, create pac/<chip>/regs.blood, boards/<board>/board.blood implementing hal/ services, and compiler/rt/<chip>.ld. Verify with check, test, and build, and note whether you tested on hardware, QEMU, or simulator only.
```

---

## 🤝 Contributing

New boards, peripheral maps, drivers, examples, Wokwi templates, and docs are warmly welcome!
- Read **[CONTRIBUTING.md](CONTRIBUTING.md)** and **[docs/adding-a-board.md](docs/adding-a-board.md)**.
- Browse **[docs/roadmap.md](docs/roadmap.md)** for open ideas (more STM32 Nucleo families, Arduino Uno R3 experiments, SRAM allocator adapter, interrupt ring buffers).

## 📄 License & Attribution

Released under the **[MIT License](LICENSE)**. See **[NOTICE.md](NOTICE.md)** for trademark disclaimers and credit to [`nskier/blood-esp`](https://github.com/nskier/blood-esp) and [`anomalyco/blood`](https://github.com/anomalyco/blood).

Directory profile: [blood.so](https://blood.so/project/saie12--blood-embedded/) · Ecosystem resources: [Awesome Blood](https://awesome-blood.com/), [useblood.dev](https://useblood.dev/).
