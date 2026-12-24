#!/bin/sh
# Boots leeos on QEMU `virt` (tools/image.sh first): the console is this
# terminal; `halt` in the shell stops the machine (or Ctrl-A X).
here="$(cd "$(dirname "$0")/.." && pwd)"
exec qemu-system-riscv64 -machine virt -bios none -m 512M -nographic \
  -global virtio-mmio.force-legacy=false \
  -drive file="$here/build/disk.img",if=none,format=raw,id=x0 \
  -device virtio-blk-device,drive=x0,bus=virtio-mmio-bus.0 \
  -kernel "$here/build/leeos"
