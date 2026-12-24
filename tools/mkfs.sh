#!/bin/sh
# Makes a leeos disk image: tools/mkfs.sh OUT.img NAME=PATH ...
# (tools/Mkfs.lee, built natively once into build/mkfs, writes hex; xxd makes the bytes).
set -e
here="$(cd "$(dirname "$0")/.." && pwd)"
if [ -z "$LEE" ]; then
  LEE=lee
  [ -x /Users/Shared/ccc/2027/lee/target/debug/lee ] && LEE=/Users/Shared/ccc/2027/lee/target/debug/lee
fi
exe="$here/build/mkfs"
if [ ! -x "$exe" ] || [ -n "$(find "$here/tools/Mkfs.lee" "$here/src/Leeos/Fs.lee" -newer "$exe")" ]; then
  mkdir -p "$here/build"
  (cd "$here" && "$LEE" build -o "$exe" tools/Mkfs.lee > /dev/null)
fi
out=$1; shift
"$exe" "$out.hex" "$@"
xxd -r -p "$out.hex" > "$out"
rm -f "$out.hex"
