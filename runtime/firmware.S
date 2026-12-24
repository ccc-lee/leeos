# leeos boot: QEMU `virt` with -bios none starts every hart here, in
# machine mode, at 0x80000000. Hart 0 sets up the machine for a kernel in
# supervisor mode and drops into it; the others park.
#   PMP      one NAPOT region: S and U may access all memory (the page
#            tables, not PMP, keep processes apart)
#   medeleg  misaligned accesses, access faults, illegal instructions,
#            breakpoints, ecall from U, page faults (0-8, 12, 13, 15) go to S
#   mideleg  supervisor software, timer and external interrupts go to S
#   menvcfg  STCE: the Sstc extension, S-mode timer `stimecmp`
#   mcounteren, scounteren  S and U may read `time`
# The kernel itself (s_start) runs in S mode with paging off (satp = 0).
  .section .text.init
  .globl _start
_start:
  csrr t0, mhartid
  bnez t0, park
  la sp, __stack_top
  la t0, m_trap
  csrw mtvec, t0
  li t0, -1
  csrw pmpaddr0, t0
  li t0, 0x1f
  csrw pmpcfg0, t0
  li t0, 0xb1ff
  csrw medeleg, t0
  li t0, 0x222
  csrw mideleg, t0
  li t0, 1
  slli t0, t0, 63
  csrs 0x30a, t0          # menvcfg.STCE
  li t0, -1
  csrw mcounteren, t0
  csrw 0x106, t0          # scounteren
  csrw satp, zero
  csrw mie, zero
  li t0, 0x1800           # mstatus.MPP := S (01)
  csrc mstatus, t0
  li t0, 0x800
  csrs mstatus, t0
  li t0, 0x6000           # mstatus.FS: the C library uses the FPU
  csrs mstatus, t0
  la t0, s_start
  csrw mepc, t0
  mret

park:
  wfi
  j park

# A trap into machine mode means a bug: report it on the UART and stop.
  .align 4
m_trap:
  la a0, m_trap_msg
  call leeos_m_puts
  csrr a0, mcause
  call leeos_m_hex
  csrr a0, mepc
  call leeos_m_hex
  li t0, 0x100000
  li t1, 0x13333           # test device: fail, exit code 1
  sw t1, 0(t0)
1: j 1b

# Supervisor mode from here on.
s_start:
  la sp, __stack_top
  csrwi fcsr, 0
  la t0, __bss_start
  la t1, __bss_end
1:
  bgeu t0, t1, 2f
  sd zero, 0(t0)
  addi t0, t0, 8
  j 1b
2:
  .option push
  .option norelax
  la gp, __global_pointer$
  .option pop
  li a0, 0
  li a1, 0
  call main
  call exit
3: j 3b

  .section .rodata
m_trap_msg: .asciz "\nleeos: trap into machine mode: mcause, mepc = "
