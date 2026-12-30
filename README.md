# blood-embedded

**Zero-C bare-metal embedded toolkit, HAL, simulator, and examples for the [Blood](https://github.com/anomalyco/blood) programming language.**

> [!WARNING]
> **Experimental / Pre-Alpha:** Blood itself is early pre-alpha (`0.0.27`). Do **not** use this project for safety-critical or production firmware. Blood's cryptography and TLS are unaudited. Independent community project — not affiliated with Anomaly, STMicroelectronics, Arduino, or Espressif (see [NOTICE.md](NOTICE.md)).

Write your firmware **once** using Blood `service` contracts (`Led`, `Button`, `Timer`, `Uart`, `Adc`):
- **Simulate & test on your laptop** with zero hardware (`provide { SimLed, SimUart, ... }`)
- **Run on real STM32 NUCLEO-F446RE hardware** with **zero `.c` files** (pure Blood → freestanding LLVM IR → `thumbv7em-none-eabihf` → ST-LINK USB!)

---

## Supported Boards

| Board | MCU | Status | Built-in Peripherals |
|---|---|---|---|
| **STM32 NUCLEO-F446RE** | STM32F446RET6 (Cortex-M4F, 512 KB Flash, 128 KB SRAM) | **Primary** | LD2 (`PA5`), B1 (`PC13`), ST-LINK VCP `USART2` (`PA2`/`PA3`), Internal Temp (`ADC1_IN18`) |
| Arduino Uno R3 | ATmega328P (8-bit AVR, 32 KB Flash, 2 KB SRAM) | Planned (v0.2 pure logic) | Onboard LED (`PB5`) |
| ESP32-C3 / C6 (RISC-V) | RV32IMAC | See also [`nskier/blood-esp`](https://github.com/nskier/blood-esp) | GPIO, UART, DMA |

---

## Repository Layout

```text
blood-embedded/
├── hal/                     # Pure Blood `service` contracts (Led, Button, Timer, Uart, Adc)
├── pac/stm32f446/           # STM32F446RET6 register addresses & bits (RM0390)
├── boards/nucleo-f446re/    # Zero-C Blood board support layers (`NucleoLed`, `NucleoUart`, ...)
├── sim/                     # Laptop terminal board simulator (no hardware needed!)
├── examples/                # blink_sos, button_modes, uart_console, temp_monitor
├── drivers/                 # Community I2C/SPI/UART sensor & display drivers
├── compiler/
│   ├── rt/                  # Zero-C Cortex-M4F LLVM IR vector table, MMIO & linker script
│   └── ir_pipeline/         # `retarget_cm4.py` (Blood wasm32 IR -> thumbv7em-none-eabihf ELF/BIN)
├── tools/blood-embedded     # Unified CLI: doctor, check, test, sim, build, size, asm, flash, monitor
└── docs/                    # adding-a-board.md, roadmap.md, wokwi.md
```

---

## Measured Firmware Sizes & Physical Hardware Verification (`NUCLEO-F446RE`)

All four firmwares link with **zero `.c` files**, **zero `.s` files**, **zero undefined symbols**, and **zero OS calls**. Every example was flashed over built-in ST-LINK/V2-1 (`~0.44 s`) and verified on a real **STM32 NUCLEO-F446RE** (`STM32F446`, `chipid 0x421`, 512 KB Flash, 128 KB SRAM):

| Example | Entry | Flash (`.text`) | RAM (`.data` + `.bss`) | % of 512 KB Flash | Real Hardware Verification |
|---|---|---:|---:|---:|---|
| `blink_sos` | `blink_sos.main` | **380 B** | **0 B** | 0.07% | Flashed in 0.432 s, `380/380` verified, LD2 blinking SOS |
| `button_modes` | `button_modes.main` | **952 B** | **0 B** | 0.18% | Flashed in 0.441 s, 6 distinct modes (`Off`, `VerySlow`, `Slow`, `Fast`, `DoublePulse`, `Sos`) with 20 ms debounced B1 polling |
| `temp_monitor` | `temp_monitor.main` | **1,900 B** | **0 B** | 0.36% | Live `ADC1_IN18` over `/dev/ttyACM0`: `ADC=947  DIE_TEMP=26.0 C`, `ADC=945  DIE_TEMP=25.0 C` (1.0 s interval) |
| `uart_console` | `uart_console.main` | **2,304 B** | **0 B** | 0.44% | Live bidirectional `USART2` 115200 8N1 (`?` -> help, `1` -> `LD2=ON`) |

## Quick Start (No Hardware Needed!)

```bash
./tools/blood-embedded doctor
./tools/blood-embedded check
./tools/blood-embedded test
./tools/blood-embedded sim
```

## Build & Flash to STM32 NUCLEO-F446RE (Single USB Cable!)

Every NUCLEO-F446RE includes a built-in **ST-LINK/V2-1** debugger and Virtual COM Port over its single Mini-USB cable:

```bash
./tools/blood-embedded build blink_sos.main
./tools/blood-embedded size
./tools/blood-embedded asm
./tools/blood-embedded flash
```

Other ready-to-flash entries:
- `blink_sos.main` — SOS Morse code on LD2 (`PA5`)
- `button_modes.main` — Debounced button B1 (`PC13`) cycling LED modes
- `uart_console.main` — Interactive USB serial console (`./tools/blood-embedded monitor`)
- `temp_monitor.main` — Live on-chip silicon die temperature (°C) over USB serial

*(Or drag-and-drop `build/nucleo-f446re/firmware.bin` onto the mounted `NODE_F446RE` USB drive!)*

---

## How Zero-C Bare-Metal Works

1. Unmodified Blood `0.0.27` type-checks, ownership-checks, and emits freestanding 32-bit LLVM IR (`--target wasm32-unknown-unknown --emit ir`).
2. `compiler/ir_pipeline/retarget_cm4.py` drops the Wasm allocator shard, retargets user shards to `thumbv7em-none-eabihf`, and **fails loudly if any OS/syscall/wasm symbol leaks**.
3. `compiler/rt/cortex_m4_rt.ll` supplies the Cortex-M4 vector table, `Reset_Handler`, safe trap stubs, and `alwaysinline` `load volatile`/`store volatile` MMIO helpers (LTO inlines them to single `LDR`/`STR` instructions!).
4. `ld.lld` links everything with `compiler/rt/stm32f446.ld` (`--gc-sections`) into `firmware.elf` and `firmware.bin`.

## Contributing

Contributions are warmly welcome — new boards, drivers, examples, and docs! Read [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/adding-a-board.md](docs/adding-a-board.md).

## License

[MIT](LICENSE) — matches [`anomalyco/blood`](https://github.com/anomalyco/blood). See [NOTICE.md](NOTICE.md) for trademark and attribution details.
