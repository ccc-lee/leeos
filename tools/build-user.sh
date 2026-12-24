#!/bin/sh
# Builds a leeos user program: tools/build-user.sh FILE.lee OUT
# `lee build --target riscv64-virt` with tools/ucc.sh as the C compiler, so
# the program is linked with user/runtime/ (system calls by ecall, linked at 0x40000000).
set -e
here="$(cd "$(dirname "$0")/.." && pwd)"
if [ -z "$LEE" ]; then
  LEE=lee
  [ -x /Users/Shared/ccc/2027/lee/target/debug/lee ] && LEE=/Users/Shared/ccc/2027/lee/target/debug/lee
fi
src=$1; out=$2; shift 2
ffi=""
for c in "$@"; do ffi="$ffi --ffi $c"; done
LEE_TARGET_CC="$here/tools/ucc.sh" "$LEE" build --target riscv64-virt $ffi -o "$out" "$src"
