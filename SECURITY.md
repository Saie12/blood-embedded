# Security Policy

## Scope & Status

`blood-embedded` is an **experimental pre-alpha community project** targeting the Blood programming language (`0.0.27`).

- Do **not** use this project in safety-critical or production systems (no MISRA, ISO 26262, IEC 62304, or DO-178C certification).
- Blood's own cryptography and TLS libraries are unaudited. See upstream [`anomalyco/blood` SECURITY.md](https://github.com/anomalyco/blood/blob/dev/.github/SECURITY.md).

## Native FFI Symbols

`package.blood` declares four minimal FFI symbols required for bare-metal Cortex-M4F register access and timing (implemented in `compiler/rt/cortex_m4_rt.ll` for hardware builds and mocked safely in `sim/terminal_board.blood` for host simulation):

- `mmio_read32` — volatile 32-bit memory-mapped register read
- `mmio_write32` — volatile 32-bit memory-mapped register write
- `cpu_nop` — single ARM `nop` instruction for delay loops
- `cpu_wfi` — ARM `wfi` wait-for-interrupt idle instruction

## Reporting a Vulnerability

Please report security issues privately using GitHub Security Advisories on this repository:

- https://github.com/Saie12/blood-embedded/security/advisories/new

For non-sensitive bugs or build issues, open a normal GitHub issue. Do not include credentials, keys, or personal data in reports.
