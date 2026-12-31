# AGENTS.md

leeos: an operating system for RISC-V 64 (QEMU `virt`) written in Lee and proved correct in Lee.
Roadmap and version table: `doc/roadmap.md` (Chinese). Needs from Lee: `doc/lee-requests.md`.
Lee is not Lean: read `/Users/Shared/ccc/2027/lee/skills/lee/SKILL.md` (or the installed lee skill) before writing `.lee`.

- `src/Leeos/` pure kernel parts and proofs (`Spec` ⓪, `Refine`, `Sched`, `Syscall`, …); `src/Leeos.lee` imports them all.
- `kernel/Main.lee` the bootable kernel; `runtime/` its mechanism (M-mode firmware, S-mode trap entry and context
  switch in assembly, the system calls Lee's C library needs, link script); `tools/build.sh` builds a kernel: `lee build --target
  riscv64-virt` with `LEE_TARGET_CC=tools/cc.sh`, which swaps Lee's `runtime/virt` for leeos's `runtime/`.
- `qemu/` kernel tests booted on QEMU (`tools/qemu-test.sh`; not under `tests/`, which `lee test` runs on the host).
- `user/` user programs in Lee and their runtime.
- Models of the machine stay in Lee (`import Models.Rv64`, `Models.Platform`, `Models.RiscV`): use them, don't copy them.

Rules:

- Test with `./test.sh` (`--quick`: only `lee test`) before each commit. `LEE` picks the lee executable (lee ≥ 2.50; default: `lee` on
  PATH, installed with `cargo install --git https://github.com/ccc-lee/lee --tag vX.Y.Z lee`); to try the Lee
  repository's newest build, `LEE=/Users/Shared/ccc/2027/lee/target/debug/lee ./test.sh`.
- Never edit the lee repository: write what Lee should change into `doc/lee-requests.md` and work around it.
- Commits: `<area>: <what changed>`, one per version or step; mark the version ✅ in the roadmap. Don't push without
  the user's OK.
- The machine has 8 GB: keep parallel jobs modest. Ask before installing software.
- Proofs: no `sorry`, no `smt` (it adds axioms); `lee-check --show` must list only the assumptions the roadmap names.
