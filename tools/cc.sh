#!/bin/sh
# The C compiler for `lee build --target riscv64-virt` (LEE_TARGET_CC): runs
# riscv64-unknown-elf-gcc with leeos's runtime/ in place of Lee's
# runtime/virt (link script, start code, trap entry, system calls), since
# lee build cannot be told to use another runtime (doc/lee-requests.md #1).
here="$(cd "$(dirname "$0")/.." && pwd)"
rt="$here/runtime"
for a in "$@"; do
  case "$a" in
    */runtime/virt/link.ld) a="$rt/link.ld" ;;
    */runtime/virt/crt.S) a="$rt/firmware.S" ;;
    */runtime/virt/trap.S) a="$rt/trap.S" ;;
    */runtime/virt/sys.c) a="$rt/sys.c" ;;
  esac
  set -- "$@" "$a"
  shift
done
exec "${LEEOS_GCC:-riscv64-unknown-elf-gcc}" "$@"
