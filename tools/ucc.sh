#!/bin/sh
# The C compiler for a leeos user program (LEE_TARGET_CC of tools/build-user.sh):
# riscv64-unknown-elf-gcc with leeos's user/runtime/ in place of Lee's
# runtime/virt (link script, start code, trap entry, system calls), since
# lee build cannot be told to use another runtime (doc/lee-requests.md #1).
here="$(cd "$(dirname "$0")/.." && pwd)"
rt="$here/user/runtime"
for a in "$@"; do
  case "$a" in
    */runtime/virt/link.ld) a="$rt/link.ld" ;;
    */runtime/virt/crt.S) a="$rt/crt.S" ;;
    */runtime/virt/trap.S) a="$rt/trap.S" ;;
    */runtime/virt/sys.c) a="$rt/sys.c" ;;
  esac
  set -- "$@" "$a"
  shift
done
# Lee's libc has no input: getchar and fgetc go to user/runtime/sys.c (read)
exec "${LEEOS_GCC:-riscv64-unknown-elf-gcc}" -Wl,--wrap=getchar -Wl,--wrap=fgetc "$@"
