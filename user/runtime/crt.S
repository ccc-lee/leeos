# Start of a leeos user program. The kernel enters here in user mode with
# the image's .bss already zero, argc in a0, argv in a1 and sp below the
# argument strings.
  .section .text.init
  .globl _start
_start:
  .option push
  .option norelax
  la gp, __global_pointer$
  .option pop
  csrwi fcsr, 0
  call main
  call exit
1: j 1b
