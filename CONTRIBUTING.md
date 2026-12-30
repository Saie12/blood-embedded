# Contributing to `blood-embedded`

Thank you for helping build an open, beginner-friendly bare-metal ecosystem for Blood!
This repo follows the spirit of the `rust-embedded` community: small, composable layers,
clear board separation, and honest benchmarks.

## Ways to Contribute

1. **Add a board** (`boards/<your-board>/`) — see [docs/adding-a-board.md](docs/adding-a-board.md)
2. **Add a peripheral register map** (`pac/<chip>/regs.blood`) sourced from public datasheets
3. **Add a driver** (`drivers/<part>/`) built **only** on `hal/` service contracts
4. **Add an example** (`examples/<name>.blood`) that works in `sim/` **and** on real hardware
5. **Improve docs, QEMU tests, or tooling** (`docs/`, `tools/`, `compiler/`)

## Rules & Pull Request Checklist

- **MIT-compatible original code only.** Do not copy proprietary vendor HAL code. Derive register constants from public reference manuals.
- **No `.c` files** in core board/HAL/example code (keep bare-metal runtime pure Blood + minimal LLVM IR where needed).
- **Zero-heap check:** Pure firmware helpers should pass `@budget(max_heap_allocs: 0)` tests where practical.
- **No OS/crypto leaks:** Verify `./tools/blood-embedded check`, `./tools/blood-embedded test`, and at least one Cortex-M build pass cleanly.
- **Be honest about hardware testing:** State clearly whether you tested on physical hardware, QEMU, or simulator only.
