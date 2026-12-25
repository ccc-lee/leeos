# leeos

English | [繁體中文](README.tw.md)

An operating system for RISC-V 64 (QEMU `virt`) written in [Lee](https://github.com/ccc2027/lee), and proved correct in Lee.

## What it has

- **A kernel in Lee**, running in supervisor mode. Every decision — page tables, page frames, scheduling, system
  calls, processes, the file system — is Lee code. The only other code is in `runtime/`: a small machine-mode boot
  stub, one context-switch primitive in assembly, and a few C helpers.
- Sv39 address spaces, timer preemption, `spawn`/`wait`/`exit`, `sbrk`, stacks that grow on page faults, an ELF
  loader, a virtio block driver and a flat file system.
- **User programs in Lee** (`user/`), the shell among them: they run in user mode, each in its own address space.
- **Proofs**: the abstract specification and its isolation theorem ⓪ (`src/Leeos/Spec.lee`), and Sv32 isolation
  linked to it (`src/Leeos/Refine.lee`). The roadmap ([doc/roadmap.md](doc/roadmap.md), in Chinese) plans
  refinement ① and the end-to-end theorem.

## Running it

Needs `lee` (1.4.2 or later), `riscv64-unknown-elf-gcc`, `qemu-system-riscv64` and `xxd`.

```sh
tools/image.sh      # build the kernel (build/leeos) and its disk (build/disk.img)
tools/run.sh        # boot it on QEMU; the console is this terminal
```

The shell:

| Command | What it does |
|---|---|
| `ls` | list the files on the disk |
| `cat FILE…` | print files |
| `hello` | run a user program written in Lee |
| `help` | the built-in commands |
| `halt` | stop the machine (or press Ctrl-A, then X) |

Anything else runs the program of that name from the disk, with the line's words as its arguments. To add a
program, put `foo.lee` (with a `def main : IO Unit`) in `user/` and run `tools/image.sh` again.

## Tests

```sh
./test.sh           # lee test (proofs, host tests), then every qemu/*.lee booted on QEMU
./test.sh --quick   # lee test only
```

`LEE` chooses the lee executable (default: `lee` on PATH).
