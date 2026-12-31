#!/bin/sh
# Produce a minimal self-contained archive without network access.
set -eu
[ "$#" -eq 2 ] || { echo 'usage: scripts/package.sh BINARY OUT_DIR' >&2; exit 2; }
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BINARY=$1
OUT=$2
if [ -L "$BINARY" ] || [ ! -f "$BINARY" ] || [ ! -x "$BINARY" ]; then
    echo 'BINARY must be an executable regular file' >&2
    exit 2
fi
mkdir -p "$OUT"
STAGE=$(mktemp -d)
ARCHIVE=$(mktemp "$OUT/.ftlzig-package.XXXXXX")
trap 'rm -rf "$STAGE"; rm -f "$ARCHIVE"' EXIT HUP INT TERM
cp "$BINARY" "$STAGE/ftlzig"
cp "$ROOT/README.md" "$STAGE/README.md"
tar -C "$STAGE" -cJf "$ARCHIVE" ftlzig README.md
mv -f "$ARCHIVE" "$OUT/ftlzig-linux-x86_64.tar.xz"
