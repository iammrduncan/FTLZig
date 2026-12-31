#!/bin/sh
set -eu
if [ "$#" -ne 2 ]; then
    echo 'usage: scripts/package.sh BINARY OUT_DIR' >&2
    exit 2
fi
binary=$1
out_dir=$2
[ -f "$binary" ] && [ -x "$binary" ] || { echo 'package input must be an executable file' >&2; exit 2; }
mkdir -p "$out_dir"
archive="$out_dir/ftlzig-linux-x86_64.tar.xz"
tmp="$out_dir/.ftlzig-package.$$"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp"
cp "$binary" "$tmp/ftlzig"
cp README.md "$tmp/README.md"
tar -cJf "$archive" -C "$tmp" ftlzig README.md
