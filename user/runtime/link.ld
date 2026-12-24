/* A leeos user program: code at 0x40000000 (the user part of every
   address space); data on its own page, so the kernel can map code
   read-execute and data read-write. The heap grows from the end of the
   image with the `sbrk` system call; the stack grows down from
   0x80000000 (the kernel maps stack pages on demand). */
OUTPUT_ARCH(riscv)
ENTRY(_start)
SECTIONS {
  . = 0x40000000;
  .text : { *(.text.init) *(.text .text.*) }
  .rodata : { *(.rodata .rodata.* .srodata .srodata.*) }
  . = ALIGN(4096);
  .data : { *(.data .data.*) __global_pointer$ = . + 0x800; *(.sdata .sdata.*) }
  .bss : { __bss_start = .; *(.bss .bss.* .sbss .sbss.* COMMON) . = ALIGN(16); __bss_end = .; }
  _end = .;
}
