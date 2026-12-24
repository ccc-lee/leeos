# leeos

An operating system for RISC-V 64 (QEMU `virt`) written in [Lee](https://github.com/ccc2027/lee), and proved correct in Lee.

- The kernel runs in supervisor mode; every decision (page tables, frames, scheduling, system calls, processes, the
  file system) is Lee. A small M-mode boot stub, one context-switch primitive in assembly and a few C helpers are the
  only other code (`runtime/`).
- Sv39 address spaces, timer preemption, `spawn`/`wait`/`exit`, `sbrk`, stacks grown on page faults, a virtio block
  driver, a flat file system, and a shell, all as user programs written in Lee (`user/`).
- Proofs: the abstract specification and isolation (`src/Leeos/Spec.lee`), Sv32 isolation linked to it
  (`src/Leeos/Refine.lee`); the roadmap (`doc/roadmap.md`, Chinese) plans refinement ① and the end-to-end theorem.

```sh
tools/image.sh      # build/leeos (the kernel) and build/disk.img (shell, programs, files)
tools/run.sh        # boot it on QEMU: try ls, cat readme.txt, hello, halt
./test.sh           # lee test (proofs, host tests), then every qemu/*.lee booted on QEMU
```

Needs `lee`, `riscv64-unknown-elf-gcc` and `qemu-system-riscv64`.
