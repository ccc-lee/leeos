#!/bin/sh
# Builds a leeos kernel: tools/build.sh FILE.lee OUT [EXTRA.c ...]
# `lee build --target riscv64-virt` with tools/cc.sh as the C compiler, so
# the kernel is linked with leeos's runtime/ instead of Lee's runtime/virt.
set -e
here="$(cd "$(dirname "$0")/.." && pwd)"
if [ -z "$LEE" ]; then
  LEE=lee
  [ -x /Users/Shared/ccc/2027/lee/target/debug/lee ] && LEE=/Users/Shared/ccc/2027/lee/target/debug/lee
fi
src=$1; out=$2; shift 2
ffi=""
for c in "$@"; do ffi="$ffi --ffi $c"; done
LEE_TARGET_CC="$here/tools/cc.sh" "$LEE" build --target riscv64-virt $ffi -o "$out" "$src"
