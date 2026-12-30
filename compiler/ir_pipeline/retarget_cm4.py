#!/usr/bin/env python3
"""Zero-C LLVM IR retargeter: Blood (wasm32 freestanding IR) -> ARM Cortex-M4F ELF/BIN.

Compiles unmodified Blood 0.0.27 code through:
  1. `blood build <entry> --target wasm32-unknown-unknown --emit ir`
  2. Extracts user + const/glue IR shards (excludes wasm-only allocator runtime)
  3. Retargets LLVM IR to thumbv7em-none-eabihf (STM32F446RE Cortex-M4F)
  4. Scans for forbidden OS/heap/wasm symbols (fails loudly if any leak!)
  5. Links with `compiler/rt/cortex_m4_rt.ll` + `compiler/rt/stm32f446.ld` via pure LLVM/lld
  6. Emits `firmware.elf` and `firmware.bin` + prints exact Flash/RAM byte counts
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RT_LL = ROOT / "compiler" / "rt" / "cortex_m4_rt.ll"
LINKER_LD = ROOT / "compiler" / "rt" / "stm32f446.ld"

CORTEX_M4_TRIPLE = "thumbv7em-none-eabihf"
CORTEX_M4_DATALAYOUT = (
    "e-m:e-p:32:32-Fi8-i64:64-v128:64:128-a:0:32-n32-S64"
)

FORBIDDEN_SYMBOLS = (
    "llvm.wasm.",
    "@mmap(",
    "@munmap(",
    "@sigaction(",
    "@sigaltstack(",
    "@pthread_",
    "@open(",
    "@read(",
    "@write(",
    "@printf(",
    "@dprintf(",
    "@_longjmp(",
    "@getenv(",
    "@getauxval(",
)


def run(cmd: list[str], env: dict[str, str] | None = None, check: bool = True) -> subprocess.CompletedProcess[str]:
    print(f"+ {' '.join(cmd)}")
    return subprocess.run(cmd, env=env, text=True, check=check)


def sanitize_ir(text: str) -> str:
    text = re.sub(
        r'^target triple = .*$',
        f'target triple = "{CORTEX_M4_TRIPLE}"',
        text,
        flags=re.MULTILINE,
    )
    text = re.sub(
        r'^target datalayout = .*$',
        f'target datalayout = "{CORTEX_M4_DATALAYOUT}"',
        text,
        flags=re.MULTILINE,
    )
    # Remove wasm-only CPU/feature attributes emitted by Blood's wasm32 target.
    text = re.sub(r'\s*"target-features"="[^"]*"', "", text)
    text = re.sub(r'\s*"target-cpu"="[^"]*"', "", text)
    # Drop unused declarations that may reference unsupported host functions.
    cleaned_lines: list[str] = []
    for line in text.splitlines():
        if line.startswith("declare ") and any(
            bad in line for bad in (
                "@llvm.wasm.", "@dprintf(", "@dup2(", "@fflush(", "@printf(",
                "@strtod(", "@strtoll(", "@strtoull(", "@_exit(",
                "@posix_memalign(", "@malloc(", "@free(",
            )
        ):
            continue
        cleaned_lines.append(line)
    return "\n".join(cleaned_lines) + "\n"


def find_entry_symbol(ir_texts: dict[str, str], entry_hint: str) -> str:
    # Prefer exact match on Blood mangled entry symbol name.
    slug = entry_hint.replace(".", "_")
    candidates: list[str] = []
    for content in ir_texts.values():
        for m in re.finditer(r'^define\s+.*?@("?blood\$[^"\s(]+"?)\s*\(\)', content, re.MULTILINE):
            sym = m.group(1)
            candidates.append(sym)
    for sym in candidates:
        if slug in sym or "hw_main" in sym or "main$" in sym:
            return sym
    if not candidates:
        raise RuntimeError(
            "No Blood entry function found in IR shards. Ensure entry takes () -> u8."
        )
    return candidates[0]


def find_tool(name: str, fallbacks: tuple[str, ...] = ()) -> str:
    for cand in (name, *fallbacks):
        found = shutil.which(cand)
        if found:
            return found
    raise RuntimeError(f"Required tool not found on PATH: {name} (tried: {name}, {', '.join(fallbacks)})")


def build_firmware(entry: str, out_dir: Path, opt_level: str = "s") -> tuple[Path, Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    ir_dir = out_dir / "ir_wasm"
    if ir_dir.exists():
        shutil.rmtree(ir_dir)

    env = os.environ.copy()
    env.setdefault("BLOOD_CPU", "generic")
    env["PATH"] = f"{Path.home() / '.blood' / 'bin'}:{env.get('PATH', '')}"

    blood_bin = find_tool("blood")
    clang_bin = find_tool("clang")
    lld_bin = find_tool("ld.lld")
    objcopy_bin = find_tool("llvm-objcopy", ("arm-none-eabi-objcopy", "objcopy"))
    size_bin = find_tool("llvm-size", ("arm-none-eabi-size", "size"))

    # 1. Emit plain freestanding wasm32 IR from unmodified Blood compiler.
    run(
        [blood_bin, "build", entry, "--target", "wasm32-unknown-unknown", "--emit", "ir", "-o", str(ir_dir)],
        env=env,
    )

    # 2. Gather user, const, and glue shards (skip wasm runtime `*-rt.ll` and host wrapper `*-entry.ll`).
    selected_shards = sorted(
        p for p in ir_dir.glob("*.ll")
        if not p.name.endswith("-rt.ll")
        and not p.name.endswith("-entry.ll")
        and "shard_std_" not in p.name
    )
    if not selected_shards:
        raise RuntimeError(f"No user IR shards found in {ir_dir}")

    # Check if any user shard calls std helpers we should warn about.
    ir_texts: dict[str, str] = {}
    objs: list[Path] = []
    entry_sym: str | None = None

    for shard in selected_shards:
        raw = shard.read_text(encoding="utf-8")
        cleaned = sanitize_ir(raw)
        ir_texts[shard.name] = cleaned

        # Guardrail: forbid OS / wasm calls in bare-metal firmware definitions.
        for line in cleaned.splitlines():
            if line.lstrip().startswith("call ") or line.lstrip().startswith("tail call "):
                for bad in FORBIDDEN_SYMBOLS:
                    if bad in line:
                        raise RuntimeError(
                            f"Forbidden OS/wasm call '{bad}' found in {shard.name}:\n  {line.strip()}\n"
                            "Keep bare-metal Blood firmware zero-heap and OS-free!"
                        )

        arm_ll = out_dir / f"{shard.stem}.arm.ll"
        arm_ll.write_text(cleaned, encoding="utf-8")
        objs.append(arm_ll)

    entry_sym = find_entry_symbol(ir_texts, entry)
    clean_sym = entry_sym.strip('"')
    print(f"Detected Blood bare-metal entry: @{entry_sym}")

    # Rewrite define attributes cleanly (insert alwaysinline before '{' only if not already present)
    for name, text in list(ir_texts.items()):
        if f"@{entry_sym}(" in text:
            def _add_inline(m: re.Match[str]) -> str:
                hdr = m.group(1)
                if "alwaysinline" in hdr:
                    return m.group(0)
                hdr = hdr.replace("inlinehint", "").replace(" #0", " alwaysinline #0")
                if "alwaysinline" not in hdr:
                    hdr = hdr.rstrip() + " alwaysinline "
                return hdr + "{"
            updated = re.sub(
                rf'^(define\s+.*?@{re.escape(entry_sym)}\(\)[^{{]*)\{{',
                _add_inline,
                text,
                count=1,
                flags=re.MULTILINE,
            )
            if updated != text:
                (out_dir / f"{Path(name).stem}.arm.ll").write_text(updated, encoding="utf-8")

    # 3. Generate tiny LLVM IR shim connecting Reset_Handler -> Blood entry!
    shim_ll = out_dir / "blood_entry_shim.ll"
    shim_ll.write_text(
        f"""source_filename = "blood_entry_shim"
target datalayout = "{CORTEX_M4_DATALAYOUT}"
target triple = "{CORTEX_M4_TRIPLE}"

declare hidden fastcc i8 @{entry_sym}()

define i8 @blood_embedded_entry() alwaysinline nounwind {{
entry:
  %rc = call fastcc i8 @{entry_sym}()
  ret i8 %rc
}}
""",
        encoding="utf-8",
    )
    objs.append(shim_ll)
    objs.append(RT_LL)

    # 4. True full-module LTO via llvm-link + clang -Os!
    llvm_link_bin = find_tool("llvm-link")
    linked_bc = out_dir / "firmware_linked.bc"
    run([llvm_link_bin, "-o", str(linked_bc), *[str(o) for o in objs]])

    firmware_obj = out_dir / "firmware.o"
    run([
        clang_bin,
        "-target", CORTEX_M4_TRIPLE,
        "-mcpu=cortex-m4",
        "-mfpu=fpv4-sp-d16",
        "-mfloat-abi=hard",
        "-mthumb",
        f"-O{opt_level}",
        "-ffreestanding",
        "-nostdlib",
        "-ffunction-sections",
        "-fdata-sections",
        "-c", str(linked_bc),
        "-o", str(firmware_obj),
    ])

    # 5. Link with ld.lld using declarative STM32F446 linker script + GC dead sections!
    elf_path = out_dir / "firmware.elf"
    bin_path = out_dir / "firmware.bin"
    map_path = out_dir / "firmware.map"
    run([
        lld_bin,
        "-T", str(LINKER_LD),
        "--gc-sections",
        "-Map", str(map_path),
        "-o", str(elf_path),
        str(firmware_obj),
    ])

    run([objcopy_bin, "-O", "binary", str(elf_path), str(bin_path)])

    print("\n=== Firmware Size (STM32F446RE — 512 KB Flash, 128 KB SRAM) ===")
    run([size_bin, str(elf_path)])
    print(f"Raw binary: {bin_path} ({bin_path.stat().st_size} bytes)")
    print(f"Entry symbol: {clean_sym}")
    return elf_path, bin_path


def main() -> int:
    parser = argparse.ArgumentParser(description="Retarget Blood LLVM IR to STM32F446RE Cortex-M4F")
    parser.add_argument("entry", help="Blood entry function (e.g. blood_embedded.blink_sos_hw)")
    parser.add_argument("-o", "--out", default=str(ROOT / "build" / "nucleo-f446re"), help="Output directory")
    parser.add_argument("--opt", default="s", choices=["0", "1", "2", "3", "s", "z"], help="LLVM optimization level (try 'z' for larger apps; 's' for smallest blink_sos)")
    args = parser.parse_args()

    try:
        build_firmware(args.entry, Path(args.out), opt_level=args.opt)
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
