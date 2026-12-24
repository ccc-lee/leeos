#!/bin/sh
# Links programs into a kernel image (until they come from the disk):
#   tools/embed.sh OUT.S NAME=FILE ...
# writes an assembly file defining `leeos_progs`, which returns the address
# of a table: count, then per program the address of its name (a C
# string), of its bytes and its size (8 bytes each). Give OUT.S to
# tools/build.sh as an extra file; Leeos.Kernel.progs reads the table.
set -e
out=$1; shift
{
  echo "  .section .text"
  echo "  .globl leeos_progs"
  echo "leeos_progs:"
  echo "  la a0, leeos_prog_table"
  echo "  ret"
  echo "  .section .rodata"
  echo "  .balign 8"
  echo "leeos_prog_table:"
  echo "  .quad $#"
  i=0
  for a in "$@"; do
    echo "  .quad leeos_prog_name_$i, leeos_prog_data_$i, leeos_prog_end_$i - leeos_prog_data_$i"
    i=$((i + 1))
  done
  i=0
  for a in "$@"; do
    name=${a%%=*}; file=${a#*=}
    echo "leeos_prog_name_$i: .asciz \"$name\""
    echo "  .balign 4096"
    echo "leeos_prog_data_$i: .incbin \"$(cd "$(dirname "$file")" && pwd)/$(basename "$file")\""
    echo "leeos_prog_end_$i:"
    i=$((i + 1))
  done
} > "$out"
