#!/bin/sh
# Boots each kernel test on QEMU `virt` and checks its output:
#   tools/qemu-test.sh qemu/X.lee ...
# A test is a kernel (built by tools/build.sh). Its comment lines say:
#   -- expect: TEXT   this line must appear in the console output (in order; other lines may come between)
#   -- input: TEXT    a line typed on the console (all of them, in order; printf %b escapes such as
#                     \177 for the Backspace key)
#   -- await: TEXT    type the input only once TEXT has appeared in the output (a prompt): output
#                     that waits in a buffer until input comes fails the test
#   -- qemu: ARGS     extra QEMU arguments (e.g. a disk)
#   -- before: CMD    a shell command run first (from the repository root, e.g. to build a disk image)
#   -- timeout: SECS  (default 60)
#   -- ffi: FILE      an extra C or assembly file linked into the kernel (after the before commands)
# The kernel must stop through the test device with code 0 (it passes) before the timeout.
here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$here"
out=build/qemu
mkdir -p "$out"
fail=0
for f in "$@"; do
  n=$(basename "$f" .lee)
  printf '%-16s' "$n"
  sed -n 's/^-- before: //p' "$f" > "$out/$n.before"
  if ! sh -e "$out/$n.before" > "$out/$n.before.log" 2>&1; then
    echo "FAIL (before)"; tail -5 "$out/$n.before.log"; fail=1; continue
  fi
  if ! tools/build.sh "$f" "$out/$n" $(sed -n 's/^-- ffi: //p' "$f") > "$out/$n.build.log" 2>&1; then
    echo "FAIL (build)"; tail -10 "$out/$n.build.log"; fail=1; continue
  fi
  sed -n 's/^-- input: //p' "$f" | while IFS= read -r l; do printf '%b\r' "$l"; done > "$out/$n.in"
  sed -n 's/^-- expect: //p' "$f" > "$out/$n.expect"
  args=$(sed -n 's/^-- qemu: //p' "$f" | tr '\n' ' ')
  secs=$(sed -n 's/^-- timeout: //p' "$f"); secs=${secs:-60}
  # stdin: the input lines through a fifo whose writer stays open until QEMU stops
  rm -f "$out/$n.fifo"; mkfifo "$out/$n.fifo"
  timeout "$secs" qemu-system-riscv64 -machine virt -bios none -m 512M \
    -nographic -serial mon:stdio $args -kernel "$out/$n" < "$out/$n.fifo" > "$out/$n.out" 2>&1 &
  qpid=$!
  await=$(sed -n 's/^-- await: //p' "$f")
  {
    if [ -n "$await" ]; then
      while ! grep -qF -- "$await" "$out/$n.out" 2> /dev/null; do sleep 0.2; done
    fi
    cat "$out/$n.in"; exec sleep "$secs"
  } > "$out/$n.fifo" &
  wpid=$!
  wait $qpid
  code=$?
  kill $wpid 2> /dev/null; wait $wpid 2> /dev/null
  rm -f "$out/$n.fifo"
  # the console as a terminal shows it: no CRs, backspaces applied
  tr -d '\r' < "$out/$n.out" | perl -pe '1 while s/[^\x08\n]\x08//' > "$out/$n.txt"
  # every expected line, in order
  if ! awk 'NR == FNR { want[++n] = $0; next } k < n && index($0, want[k + 1]) { k++ } END { exit k == n ? 0 : 1 }' \
      "$out/$n.expect" "$out/$n.txt"; then
    echo "FAIL (output)"; tail -15 "$out/$n.txt"; fail=1; continue
  fi
  if [ $code -ne 0 ]; then
    echo "FAIL (exit $code)"; tail -5 "$out/$n.txt"; fail=1; continue
  fi
  echo ok
done
exit $fail
