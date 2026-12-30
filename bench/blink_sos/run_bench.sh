#!/usr/bin/env bash
# Reproducible space-optimized STM32F446RE `blink_sos` benchmark & hardware verifier.
# Every target shares the exact same `compiler/rt/stm32f446.ld` linker script and
# 16-word Cortex-M4F vector table. Pass `--keep` to keep built `.bin` files in `bench/blink_sos/out/`.
set -euo pipefail

KEEP=0
if [[ "${1:-}" == "--keep" ]]; then
  KEEP=1
fi

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
OUT="$HERE/out"
LD="$ROOT/compiler/rt/stm32f446.ld"
rm -rf "$OUT" && mkdir -p "$OUT"

measure() {
  local label="$1" elf="$2"
  local sizes insns
  sizes="$(llvm-size "$elf" | tail -n 1 | awk '{print $1 "\t" $2 "\t" $3 "\t" $4}')"
  insns="$(llvm-objdump -d "$elf" | grep -cE '^\s*[0-9a-f]+:\s' || true)"
  printf "%-32s\t%s\t%s\n" "$label" "$sizes" "$insns"
}

echo -e "Target\ttext\tdata\tbss\ttotal\tinsns"

# 1. Blood (unmodified Blood 0.0.27 -> Cortex-M4F -Os)
"$ROOT/tools/blood-embedded" build blink_sos.main -o "$OUT/blood_os" --opt s >/dev/null 2>&1
llvm-objcopy -O binary "$OUT/blood_os/firmware.elf" "$OUT/blood_os.bin"
measure "Blood (blood-embedded -Os)" "$OUT/blood_os/firmware.elf"

# 2. Embedded C (arm-none-eabi-gcc -Os & -flto)
arm-none-eabi-gcc -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb \
  -Os -flto -ffreestanding -nostdlib -ffunction-sections -fdata-sections \
  -c "$HERE/blink_sos.c" -o "$OUT/c_gcc.o"
arm-none-eabi-gcc -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb \
  -Os -flto -ffreestanding -nostdlib -Wl,--gc-sections -T "$LD" \
  "$OUT/c_gcc.o" -o "$OUT/c_gcc.elf"
llvm-objcopy -O binary "$OUT/c_gcc.elf" "$OUT/c_gcc.bin"
measure "Embedded C (GCC -Os -flto)" "$OUT/c_gcc.elf"

# 3. Embedded C (clang -Oz)
clang -target thumbv7em-none-eabihf -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb \
  -Oz -ffreestanding -nostdlib -ffunction-sections -fdata-sections \
  -c "$HERE/blink_sos.c" -o "$OUT/c_clang_z.o"
ld.lld -T "$LD" --gc-sections -o "$OUT/c_clang_z.elf" "$OUT/c_clang_z.o"
llvm-objcopy -O binary "$OUT/c_clang_z.elf" "$OUT/c_clang_z.bin"
measure "Embedded C (Clang -Oz)" "$OUT/c_clang_z.elf"

# 4. Embedded C++ (clang++ -Oz -fno-exceptions -fno-rtti)
clang++ -target thumbv7em-none-eabihf -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb \
  -Oz -fno-exceptions -fno-rtti -ffreestanding -nostdlib -ffunction-sections -fdata-sections \
  -c "$HERE/blink_sos.cpp" -o "$OUT/cpp_clang_z.o"
ld.lld -T "$LD" --gc-sections -o "$OUT/cpp_clang_z.elf" "$OUT/cpp_clang_z.o"
llvm-objcopy -O binary "$OUT/cpp_clang_z.elf" "$OUT/cpp_clang_z.bin"
measure "Embedded C++ (Clang -Oz)" "$OUT/cpp_clang_z.elf"

# 5. Embedded Rust (no_std, panic=abort, opt-level=z, single CGU)
clang -target thumbv7em-none-eabihf -mcpu=cortex-m4 -mthumb -c -x assembler - -o "$OUT/rust_vec.o" <<'ASM'
.section .isr_vector, "a", %progbits
.word _estack
.word Reset_Handler
.word Default_Handler
.word HardFault_Handler
.word Default_Handler
.word Default_Handler
.word Default_Handler
.word 0
.word 0
.word 0
.word 0
.word Default_Handler
.word Default_Handler
.word 0
.word Default_Handler
.word Default_Handler
ASM
rustc --edition=2024 --target thumbv7em-none-eabihf \
  -C opt-level=z -C panic=abort -C codegen-units=1 -C embed-bitcode=no \
  --emit=obj "$HERE/blink_sos.rs" -o "$OUT/rust_z.o"
ld.lld -T "$LD" --gc-sections -o "$OUT/rust_z.elf" "$OUT/rust_vec.o" "$OUT/rust_z.o"
llvm-objcopy -O binary "$OUT/rust_z.elf" "$OUT/rust_z.bin"
measure "Embedded Rust (no_std -Oz)" "$OUT/rust_z.elf"

if [[ "$KEEP" -eq 0 ]]; then
  rm -rf "$OUT"
fi
