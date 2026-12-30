# Simulating `blood-embedded` in Wokwi

Wokwi supports uploading compiled `.elf` / `.bin` firmware directly for STM32 boards —
you do **not** need to convert Blood to C to test in Wokwi!

1. Build your firmware:
   ```bash
   ./tools/blood-embedded build blood_embedded.hw_blink_sos
   ```
2. Open [wokwi.com](https://wokwi.com), choose an **STM32 Nucleo** board template.
3. Upload `build/nucleo-f446re/firmware.elf` (or reference it from a `wokwi.toml` in your project).
4. Press **Start Simulation** to watch your pure-Blood firmware drive virtual LEDs, buttons, and serial output!

*(For Tinkercad Circuits, which only accepts Arduino C/C++ sketches, see the planned companion `blood-to-c` repo on the [roadmap](roadmap.md).)*
