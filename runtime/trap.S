# leeos: the one assembly primitive the Lee kernel needs to run user code.
#
#   uint64_t leeos_run(uint64_t ctx)
#
# runs the process whose saved context is at `ctx` in user mode until it
# traps, and returns `scause`. The context (8-byte slots):
#   0-31   x0-x31 (slot 0 unused)      32  pc (sepc)
#   33     satp                        34  stval at the trap (out)
#   35     scause at the trap (out)    36-67  f0-f31     68  fcsr
# leeos_run saves the kernel's callee-saved registers in leeos_kctx, puts
# ctx in sscratch, points stvec at leeos_trap_entry, loads sepc, clears
# sstatus.SPP (return to user mode), switches satp (the kernel's RAM is
# mapped in every address space, without U, so this code keeps running),
# restores the process's registers and `sret`s. leeos_trap_entry does the
# reverse: saves every register of the process into ctx, switches back to
# satp = 0 and returns from leeos_run in the kernel. Interrupts are taken
# only in user mode (the kernel runs with sstatus.SIE = 0), so the Lee
# runtime is never interrupted.
#
# No linker relaxation: at the trap gp is the process's, not ours.
  .option norelax
  .section .text
  .globl leeos_run
  .align 4
leeos_run:
  la t0, leeos_kctx
  sd ra, 0(t0)
  sd sp, 8(t0)
  sd gp, 16(t0)
  sd tp, 24(t0)
  sd s0, 32(t0)
  sd s1, 40(t0)
  sd s2, 48(t0)
  sd s3, 56(t0)
  sd s4, 64(t0)
  sd s5, 72(t0)
  sd s6, 80(t0)
  sd s7, 88(t0)
  sd s8, 96(t0)
  sd s9, 104(t0)
  sd s10, 112(t0)
  sd s11, 120(t0)
  csrw sscratch, a0
  ld t0, 256(a0)
  csrw sepc, t0
  li t0, 0x100            # sstatus.SPP := user
  csrc sstatus, t0
  la t0, leeos_trap_entry
  csrw stvec, t0
  fld f0, 288(a0)
  fld f1, 296(a0)
  fld f2, 304(a0)
  fld f3, 312(a0)
  fld f4, 320(a0)
  fld f5, 328(a0)
  fld f6, 336(a0)
  fld f7, 344(a0)
  fld f8, 352(a0)
  fld f9, 360(a0)
  fld f10, 368(a0)
  fld f11, 376(a0)
  fld f12, 384(a0)
  fld f13, 392(a0)
  fld f14, 400(a0)
  fld f15, 408(a0)
  fld f16, 416(a0)
  fld f17, 424(a0)
  fld f18, 432(a0)
  fld f19, 440(a0)
  fld f20, 448(a0)
  fld f21, 456(a0)
  fld f22, 464(a0)
  fld f23, 472(a0)
  fld f24, 480(a0)
  fld f25, 488(a0)
  fld f26, 496(a0)
  fld f27, 504(a0)
  fld f28, 512(a0)
  fld f29, 520(a0)
  fld f30, 528(a0)
  fld f31, 536(a0)
  ld t0, 544(a0)
  fscsr t0
  ld t0, 264(a0)
  csrw satp, t0
  sfence.vma
  ld x1, 8(a0)
  ld x2, 16(a0)
  ld x3, 24(a0)
  ld x4, 32(a0)
  ld x5, 40(a0)
  ld x6, 48(a0)
  ld x7, 56(a0)
  ld x8, 64(a0)
  ld x9, 72(a0)
  ld x11, 88(a0)
  ld x12, 96(a0)
  ld x13, 104(a0)
  ld x14, 112(a0)
  ld x15, 120(a0)
  ld x16, 128(a0)
  ld x17, 136(a0)
  ld x18, 144(a0)
  ld x19, 152(a0)
  ld x20, 160(a0)
  ld x21, 168(a0)
  ld x22, 176(a0)
  ld x23, 184(a0)
  ld x24, 192(a0)
  ld x25, 200(a0)
  ld x26, 208(a0)
  ld x27, 216(a0)
  ld x28, 224(a0)
  ld x29, 232(a0)
  ld x30, 240(a0)
  ld x31, 248(a0)
  ld a0, 80(a0)
  sret

  .globl leeos_trap_entry
  .align 4
leeos_trap_entry:
  csrrw a0, sscratch, a0
  sd x1, 8(a0)
  sd x2, 16(a0)
  sd x3, 24(a0)
  sd x4, 32(a0)
  sd x5, 40(a0)
  sd x6, 48(a0)
  sd x7, 56(a0)
  sd x8, 64(a0)
  sd x9, 72(a0)
  sd x11, 88(a0)
  sd x12, 96(a0)
  sd x13, 104(a0)
  sd x14, 112(a0)
  sd x15, 120(a0)
  sd x16, 128(a0)
  sd x17, 136(a0)
  sd x18, 144(a0)
  sd x19, 152(a0)
  sd x20, 160(a0)
  sd x21, 168(a0)
  sd x22, 176(a0)
  sd x23, 184(a0)
  sd x24, 192(a0)
  sd x25, 200(a0)
  sd x26, 208(a0)
  sd x27, 216(a0)
  sd x28, 224(a0)
  sd x29, 232(a0)
  sd x30, 240(a0)
  sd x31, 248(a0)
  csrr t0, sscratch
  sd t0, 80(a0)
  csrr t0, sepc
  sd t0, 256(a0)
  csrr t0, stval
  sd t0, 272(a0)
  csrr t0, scause
  sd t0, 280(a0)
  fsd f0, 288(a0)
  fsd f1, 296(a0)
  fsd f2, 304(a0)
  fsd f3, 312(a0)
  fsd f4, 320(a0)
  fsd f5, 328(a0)
  fsd f6, 336(a0)
  fsd f7, 344(a0)
  fsd f8, 352(a0)
  fsd f9, 360(a0)
  fsd f10, 368(a0)
  fsd f11, 376(a0)
  fsd f12, 384(a0)
  fsd f13, 392(a0)
  fsd f14, 400(a0)
  fsd f15, 408(a0)
  fsd f16, 416(a0)
  fsd f17, 424(a0)
  fsd f18, 432(a0)
  fsd f19, 440(a0)
  fsd f20, 448(a0)
  fsd f21, 456(a0)
  fsd f22, 464(a0)
  fsd f23, 472(a0)
  fsd f24, 480(a0)
  fsd f25, 488(a0)
  fsd f26, 496(a0)
  fsd f27, 504(a0)
  fsd f28, 512(a0)
  fsd f29, 520(a0)
  fsd f30, 528(a0)
  fsd f31, 536(a0)
  frcsr t0
  sd t0, 544(a0)
  csrw satp, zero
  sfence.vma
  la t0, leeos_kctx
  ld ra, 0(t0)
  ld sp, 8(t0)
  ld gp, 16(t0)
  ld tp, 24(t0)
  ld s0, 32(t0)
  ld s1, 40(t0)
  ld s2, 48(t0)
  ld s3, 56(t0)
  ld s4, 64(t0)
  ld s5, 72(t0)
  ld s6, 80(t0)
  ld s7, 88(t0)
  ld s8, 96(t0)
  ld s9, 104(t0)
  ld s10, 112(t0)
  ld s11, 120(t0)
  csrr a0, scause
  ret

  .section .bss
  .align 3
  .globl leeos_kctx
leeos_kctx: .space 128
