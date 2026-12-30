# blood-embedded

**Zero-C bare-metal embedded toolkit, HAL, simulator, benchmarks, and docs for the [Blood](https://github.com/anomalyco/blood) programming language.**

> [!WARNING]
> **Experimental / Pre-Alpha:** Blood is early pre-alpha (`0.0.27`), unaudited for production cryptography, and **not certified** for MISRA, ISO 26262 (automotive), IEC 62304 (medical), or DO-178C (aerospace). Application code, HAL, PAC, board drivers, simulator, and examples are **100% pure, unmodified Blood**; Cortex-M4F lowering uses a thin zero-C LLVM IR retargeting layer because upstream Blood does not yet natively ship bare-metal MCU targets. Independent community project — see [NOTICE.md](NOTICE.md).

---

## Paste Into Your Coding Agent

Full prompt cards (including **contributing a board** and **contributing a driver/example**): **[docs/agents.md](docs/agents.md)** · Machine-readable summary: **[llms.txt](llms.txt)** · Web docs: **`site/index.html`**

**Try & Simulate (no hardware needed):**
```text
Clone https://github.com/Saie12/blood-embedded, read llms.txt and README.md, check my installed tools with ./tools/blood-embedded doctor, run ./tools/blood-embedded check, ./tools/blood-embedded test, and ./tools/blood-embedded sim.
```

**Contribute a New Board (`boards/<your-board>/`):**
```text
I want to contribute support for <YOUR_BOARD_NAME> to https://github.com/Saie12/blood-embedded. Read llms.txt, CONTRIBUTING.md, and docs/adding-a-board.md first. Create pac/<chip>/regs.blood, boards/<board>/board.blood implementing hal/ services, and compiler/rt/<chip>.ld with zero .c files. Verify with ./tools/blood-embedded check, test, and build.
```

---

## Size Benchmark: Blood vs Embedded C, C++ & Rust (`STM32F446RE`)

Identical `blink_sos` firmware sharing the exact same `compiler/rt/stm32f446.ld` linker script, 16-word Cortex-M4F vector table, `RCC`/`GPIOA` registers, SOS logic, and 4,000-iter delay loop ([reproduce with `./bench/blink_sos/run_bench.sh`](bench/blink_sos/README.md)):

| Target | Flash (`.text`) | RAM | Instructions | % of 512 KB Flash |
|---|---:|---:|---:|---:|
| **Embedded C** (`arm-none-eabi-gcc -Os`) | **244 B** | **0 B** | **68** | 0.047% |
| **Embedded C** (`clang -Oz`) | **256 B** | **0 B** | **77** | 0.049% |
| **Embedded Rust** (`no_std -Oz`, `panic=abort`) | **264 B** | **0 B** | **81** | 0.050% |
| **Blood (`blood-embedded`, `-Os`)** | **284 B** | **0 B** | **82** | **0.054%** |
| **Embedded Rust** (`no_std -Os`, `panic=abort`) | **300 B** | **0 B** | **83** | 0.057% |
| **Embedded C** (`clang -Os`) | **308 B** | **0 B** | **85** | 0.059% |
| **Embedded C++** (`clang++ -Os -fno-exceptions -fno-rtti`) | **308 B** | **0 B** | **85** | 0.059% |

---

## Live Hardware Verification (`STM32 NUCLEO-F446RE`)

All four examples link with **zero `.c`, `.h`, or `.s` files**, **zero undefined symbols**, and **zero OS calls** — flashed over the board's built-in **ST-LINK/V2-1** (`~0.44 s`) via one Mini-USB cable:

| Example | Entry | Flash (`.text`) | RAM | Real Silicon Verification |
|---|---|---:|---:|---|
| `blink_sos` | `blink_sos.main` | **284 B** | **0 B** | Verified on chip (SOS Morse on `LD2`/`PA5`) |
| `button_modes` | `button_modes.main` | **856 B** | **0 B** | 6 distinct modes (`Off`, `VerySlow`, `Slow`, `Fast`, `DoublePulse`, `Sos`), 20 ms debounced `B1` (`PC13`) |
| `temp_monitor` | `temp_monitor.main` | **1,804 B** | **0 B** | Live `ADC1_IN18` over `/dev/ttyACM0`: `ADC=947  DIE_TEMP=26.0 C`, `ADC=945  DIE_TEMP=25.0 C` (1.0 s) |
| `uart_console` | `uart_console.main` | **2,208 B** | **0 B** | Live bidirectional `USART2` 115200 8N1 (`?` -> help, `1` -> `LD2=ON`) |

---

## Quick Start

```bash
./tools/blood-embedded doctor
./tools/blood-embedded check
./tools/blood-embedded test
./tools/blood-embedded sim

# Build & flash to STM32 NUCLEO-F446RE (single USB cable)
./tools/blood-embedded build button_modes.main
./tools/blood-embedded size
./tools/blood-embedded asm
./tools/blood-embedded flash
```

*(Also runs directly in [Wokwi](docs/wokwi.md) via `firmware.elf`, or drag-and-drop `firmware.bin` onto `NOD_F446RE`!)*

---

## Repository Layout

```text
blood-embedded/
├── hal/                     # Pure Blood `service` contracts (Led, Button, Timer, Uart, Adc)
├── pac/stm32f446/           # STM32F446RET6 register addresses & bits (RM0390)
├── boards/nucleo-f446re/    # Zero-C Blood board layers (`NucleoLed`, `NucleoUart`, ...)
├── sim/                     # Laptop terminal simulator (no hardware needed!)
├── examples/                # blink_sos, button_modes, uart_console, temp_monitor
├── bench/blink_sos/         # Reproducible Blood vs C vs C++ vs Rust Cortex-M4F benchmark
├── compiler/
│   ├── rt/                  # Zero-C Cortex-M4F LLVM IR vector table, MMIO & linker script
│   └── ir_pipeline/         # `retarget_cm4.py` (Blood wasm32 IR -> thumbv7em-none-eabihf)
├── site/                    # Zero-dependency dark-mode HTML docs site (GitHub Pages ready)
├── tools/blood-embedded     # Unified CLI: doctor, check, test, sim, build, size, asm, flash, monitor
├── docs/                    # agents.md, adding-a-board.md, roadmap.md, wokwi.md
└── llms.txt                 # Machine-readable guide for AI coding agents
```

## Contributing & License

Contributions are warmly welcome — read [CONTRIBUTING.md](CONTRIBUTING.md), [docs/adding-a-board.md](docs/adding-a-board.md), and [docs/agents.md](docs/agents.md).

Released under the [MIT License](LICENSE). See [NOTICE.md](NOTICE.md) for trademark disclaimers and credit to [`nskier/blood-esp`](https://github.com/nskier/blood-esp).
