#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
    echo 'usage: sh tests/driver_cli.sh FTLZIG_BINARY' >&2
    exit 2
fi
tool=$1
tmp=$(mktemp -d "$(pwd -P)/.ftlzig-driver-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

[ "$("$tool" --version)" = 'ftlzig 0.1.0-dev' ]
if "$tool" --version unexpected >"$tmp/out" 2>"$tmp/err"; then
    echo 'version accepted an unexpected argument' >&2
    exit 1
fi
grep -q '^usage:' "$tmp/err"

if FTLZIG_ZIG="$tmp/missing-zig" "$tool" build-exe input.zig -O ReleaseSafe -o "$tmp/output" >"$tmp/out" 2>"$tmp/err"; then
    echo 'missing Zig executable unexpectedly succeeded' >&2
    exit 1
fi
grep -q 'FTLZIG_ZIG' "$tmp/err"

cat >"$tmp/fake-zig" <<'FAKE'
#!/bin/sh
case "$1" in
    version) printf '0.17.1\n' ;;
    build-exe) echo fake-compiler-diagnostic >&2; exit 23 ;;
    *) exit 24 ;;
esac
FAKE
chmod +x "$tmp/fake-zig"
[ "$("$tmp/fake-zig" version)" = '0.17.1' ]
set +e
FTLZIG_ZIG="$tmp/fake-zig" "$tool" build-exe input.zig -O ReleaseFast -o "$tmp/output" >"$tmp/out" 2>"$tmp/err"
status=$?
set -e
[ "$status" -eq 23 ]
grep -q '^fake-compiler-diagnostic$' "$tmp/err"

printf 'driver CLI checks passed\n'
