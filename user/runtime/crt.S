# Start of a leeos user program. The kernel enters here in user mode with
# sp at the top of the stack and the image's .bss already zero.
  .section .text.init
  .globl _start
_start:
  .option push
  .option norelax
  la gp, __global_pointer$
  .option pop
  csrwi fcsr, 0
  li a0, 0
  li a1, 0
  call main
  call exit
1: j 1b
