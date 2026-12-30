# Adding a New Board

Follow these 4 steps to contribute support for a new STM32, RP2040, or RISC-V board:

1. **Add register constants** in `pac/<chip>/regs.blood` using the manufacturer's public reference manual (cite the manual ID at the top of the file).
2. **Create `boards/<board-name>/board.blood`** implementing the `hal/` service contracts (`Led`, `Button`, `Timer`, `Uart`, `Adc`) using `layer`.
3. **Add memory layout & target entry** in `compiler/rt/<chip>.ld` (Flash/SRAM origins and lengths).
4. **Verify & document:**
   - Run `./tools/blood-embedded check` and `./tools/blood-embedded test`.
   - Build at least `blood_embedded.hw_blink_sos` and record the exact `llvm-size` output.
   - Add a row to the Supported Boards table in `README.md` noting whether it was tested on physical hardware, QEMU, or sim only.
