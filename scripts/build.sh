#!/bin/sh
set -eu
if [ "$#" -ne 1 ]; then
    echo 'usage: scripts/build.sh OUTPUT' >&2
    exit 2
fi
: "${FTLZIG_ZIG:?FTLZIG_ZIG must name an absolute Zig executable}"
case "$FTLZIG_ZIG" in
    /*) ;;
    *) echo 'FTLZIG_ZIG must be an absolute Zig executable path' >&2; exit 2 ;;
esac
"$FTLZIG_ZIG" build-exe -target native -mcpu=native -fllvm -flld -O ReleaseSafe -femit-bin="$1" src/main.zig
