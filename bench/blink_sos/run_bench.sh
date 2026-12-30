#!/usr/bin/env bash
# Reproducible apples-to-apples STM32F446RE `blink_sos` size benchmark:
# Pure Blood vs Embedded C (GCC / Clang) vs Embedded C++ vs Embedded Rust (no_std).
# Every target shares the exact same `compiler/rt/stm32f446.ld` linker script!
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
OUT="$HERE/out"
LD="$ROOT/compiler/rt/stm32f446.ld"
rm -rf "$OUT" && mkdir -p "$OUT"

measure() {
  local label="$1" elf="$2"
  local sizes
  sizes="$(llvm-size "$elf" | tail -n 1 | awk '{print $1 "\t" $2 "\t" $3 "\t" $4}')"
  local insns
  insns="$(llvm-objdump -d "$elf" | grep -cE '^\s*[0-9a-f]+:\s' || true)"
  printf "%-32s\t%s\t%s\n" "$label" "$sizes" "$insns"
}

echo -e "Target\ttext\tdata\tbss\ttotal\tinsns"

# 1. Blood (unmodified Blood 0.0.27 IR -> zero-C Cortex-M4F retargeter)
"$ROOT/tools/blood-embedded" build blink_sos.main -o "$OUT/blood_os" --opt s >/dev/null
measure "Blood (blood-embedded, -Os)" "$OUT/blood_os/firmware.elf"

# 2. Embedded C (arm-none-eabi-gcc -Os)
arm-none-eabi-gcc -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb \
  -Os -ffreestanding -nostdlib -ffunction-sections -fdata-sections \
  -c "$HERE/blink_sos.c" -o "$OUT/c_gcc.o"
ld.lld -T "$LD" --gc-sections -o "$OUT/c_gcc.elf" "$OUT/c_gcc.o"
measure "Embedded C (GCC -Os)" "$OUT/c_gcc.elf"

# 3. Embedded C (clang -Oz & -Os)
for opt in z s; do
  clang -target thumbv7em-none-eabihf -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb \
    "-O${opt}" -ffreestanding -nostdlib -ffunction-sections -fdata-sections \
    -c "$HERE/blink_sos.c" -o "$OUT/c_clang_${opt}.o"
  ld.lld -T "$LD" --gc-sections -o "$OUT/c_clang_${opt}.elf" "$OUT/c_clang_${opt}.o"
  measure "Embedded C (Clang -O${opt})" "$OUT/c_clang_${opt}.elf"
done

# 4. Embedded C++ (clang++ -Os -fno-exceptions -fno-rtti)
clang++ -target thumbv7em-none-eabihf -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb \
  -Os -fno-exceptions -fno-rtti -ffreestanding -nostdlib -ffunction-sections -fdata-sections \
  -c "$HERE/blink_sos.cpp" -o "$OUT/cpp_clang.o"
ld.lld -T "$LD" --gc-sections -o "$OUT/cpp_clang.elf" "$OUT/cpp_clang.o"
measure "Embedded C++ (Clang -Os)" "$OUT/cpp_clang.elf"

# 5. Embedded Rust (no_std, panic=abort, opt-level=z & opt-level=s)
for opt in z s; do
  rustc --edition=2024 --target thumbv7em-none-eabihf \
    -C "opt-level=${opt}" -C panic=abort -C codegen-units=1 \
    --emit=obj "$HERE/blink_sos.rs" -o "$OUT/rust_${opt}.o"
  # Minimal 16-entry vector table object matching the other targets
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
  ld.lld -T "$LD" --gc-sections -o "$OUT/rust_${opt}.elf" "$OUT/rust_vec.o" "$OUT/rust_${opt}.o"
  measure "Embedded Rust (no_std -O${opt})" "$OUT/rust_${opt}.elf"
done

rm -rf "$OUT"
