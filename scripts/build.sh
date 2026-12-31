#!/bin/sh
# Keep Zig invocation direct so paths remain individual argv entries.
set -eu
if [ "$#" -ne 1 ]; then echo 'usage: scripts/build.sh OUTPUT' >&2; exit 2; fi
: "${FTLZIG_ZIG:?FTLZIG_ZIG must name an absolute Zig executable}"
case "$FTLZIG_ZIG" in /*) ;; *) echo 'FTLZIG_ZIG must be absolute' >&2; exit 2;; esac
REAL_ZIG=$(readlink -f -- "$FTLZIG_ZIG") || { echo 'cannot resolve FTLZIG_ZIG path' >&2; exit 2; }
if [ ! -x "$REAL_ZIG" ]; then echo 'FTLZIG_ZIG is not executable' >&2; exit 2; fi
VERSION=$("$REAL_ZIG" version) || { echo 'cannot query FTLZIG_ZIG version' >&2; exit 2; }
if [ "$VERSION" != '0.17.1' ]; then echo "FTLZIG_ZIG must be Zig 0.17.1 (found $VERSION)" >&2; exit 2; fi
LIB=$(dirname -- "$REAL_ZIG")/lib
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
export ZIG_LIB_DIR=$LIB
exec "$REAL_ZIG" build-exe -target native -mcpu=native -fllvm -flld -O ReleaseSafe "-femit-bin=$1" "$ROOT/src/main.zig"
