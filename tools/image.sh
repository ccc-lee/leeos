#!/bin/sh
# Builds leeos: the kernel (build/leeos) and its disk (build/disk.img) with
# the shell, the user programs in user/*.lee and the text files in user/.
set -e
here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$here"
mkdir -p build/user
files=""
for f in user/*.lee; do
  n=$(basename "$f" .lee)
  tools/build-user.sh "$f" "build/user/$n"
  files="$files $n=build/user/$n"
done
for f in user/*.txt; do
  files="$files $(basename "$f")=$f"
done
tools/mkfs.sh build/disk.img $files
tools/build.sh kernel/Main.lee build/leeos
echo "built build/leeos and build/disk.img"
