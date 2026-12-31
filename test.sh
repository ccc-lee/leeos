#!/bin/sh
# leeos's tests:
#   lee test      tests/accept (proofs) and tests/run (pure kernel parts on the host)
#   qemu/         every qemu/*.lee is built as a kernel (tools/build.sh) and booted
#                 on QEMU `virt`; its `-- expect: TEXT` lines must appear in order in the
#                 console output; `-- input: TEXT` lines are typed on the console
# LEE: the lee executable (default: lee on PATH). --quick: only lee test.
set -e
cd "$(dirname "$0")"
LEE="${LEE:-lee}"
export LEE
echo "using $("$LEE" --version)"
# leeos needs lee >= 2.50: IO tail calls as jumps on bare metal (1.4.2; the
# kernel's trap loop, doc/lee-requests.md #16) and the freestanding C library
# its runtimes are written for (2.18, no newlib; 2.19 reads stdin through _read), Raw 16/32-bit access (2.49) and files through _open (2.50).
v=$("$LEE" --version | awk '{print $2}')
if [ "$(printf '%s\n2.50.0\n' "$v" | sort -t. -k1,1n -k2,2n -k3,3n | head -1)" != 2.50.0 ]; then
  echo "leeos needs lee >= 2.50.0 (found $v)" >&2; exit 1
fi
"$LEE" test
[ "$1" = "--quick" ] && exit 0
if ! command -v qemu-system-riscv64 > /dev/null || ! command -v riscv64-unknown-elf-gcc > /dev/null; then
  echo "skip qemu tests: needs qemu-system-riscv64 and riscv64-unknown-elf-gcc"; exit 0
fi
tools/qemu-test.sh qemu/*.lee
