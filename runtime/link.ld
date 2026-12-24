/* leeos on QEMU `virt` (-bios none -m 512M): RAM 0x80000000–0xA0000000.
   kernel image | Lee heap (malloc) up to 0x90000000 | page frames for
   user memory and page tables 0x90000000–0x9C000000 (Lee's frame
   allocator hands them out) | kernel stack 0x9C000000–0xA0000000. */
OUTPUT_ARCH(riscv)
ENTRY(_start)
MEMORY { RAM (rwx) : ORIGIN = 0x80000000, LENGTH = 512M }
SECTIONS {
  .text : { *(.text.init) *(.text .text.*) } > RAM
  .rodata : { *(.rodata .rodata.* .srodata .srodata.*) } > RAM
  .data : { *(.data .data.*) __global_pointer$ = . + 0x800; *(.sdata .sdata.*) } > RAM
  .bss : { __bss_start = .; *(.bss .bss.* .sbss .sbss.* COMMON) . = ALIGN(16); __bss_end = .; } > RAM
  . = ALIGN(4096);
  __kernel_end = .;
  __heap_start = .;
  __heap_end = 0x90000000;
  __frames_start = 0x90000000;
  __frames_end = 0x9C000000;
  __stack_top = ORIGIN(RAM) + LENGTH(RAM);
}
