#!/bin/sh
# Offline regression for the packaged driver; invoke via sh tests/offline_bundle.sh.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${FTLZIG_ZIG:?set FTLZIG_ZIG to the absolute Zig 0.17.1 executable}"
case "$FTLZIG_ZIG" in /*) ;; *) echo 'FTLZIG_ZIG must be absolute' >&2; exit 2;; esac
D=$(mktemp -d "${TMPDIR:-/tmp}/ftlzig regression.XXXXXX")
trap 'rm -rf "$D"' EXIT HUP INT TERM
mkdir -p "$D/package" "$D/unpacked" "$D/case with spaces" "$D/fake bin"
cat > "$D/fake bin/zig" <<'SH'
#!/bin/sh
if [ "$#" -eq 1 ] && [ "$1" = version ]; then
    echo 0.18.0
    exit 0
fi
echo invoked > "$FTLZIG_PIN_MARKER"
exit 99
SH
chmod +x "$D/fake bin/zig"
if FTLZIG_ZIG="$D/fake bin/zig" FTLZIG_PIN_MARKER="$D/fake invoked" \
    "$ROOT/scripts/build.sh" "$D/rejected compiler output" 2>"$D/fake version stderr"; then
    echo 'build helper accepted a mismatched Zig version' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q 'must be Zig 0.17.1' "$D/fake version stderr"
test ! -e "$D/fake invoked"
test ! -e "$D/rejected compiler output"
cat > "$D/version query failure zig" <<'SH'
#!/bin/sh
if [ "$#" -eq 1 ] && [ "$1" = version ]; then
    exit 7
fi
echo invoked > "$FTLZIG_PIN_MARKER"
exit 99
SH
chmod +x "$D/version query failure zig"
if FTLZIG_ZIG="$D/version query failure zig" FTLZIG_PIN_MARKER="$D/version query failure invoked" \
    "$ROOT/scripts/build.sh" "$D/rejected version query output" 2>"$D/version query failure stderr"; then
    echo 'build helper accepted a failed Zig version query' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q 'cannot query FTLZIG_ZIG version' "$D/version query failure stderr"
test ! -e "$D/version query failure invoked"
test ! -e "$D/rejected version query output"
if FTLZIG_ZIG=zig PATH="$D/fake bin:/usr/bin:/bin" FTLZIG_PIN_MARKER="$D/relative helper invoked" \
    "$ROOT/scripts/build.sh" "$D/rejected relative selector output" 2>"$D/relative selector stderr"; then
    echo 'build helper accepted a relative Zig selector' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q 'absolute' "$D/relative selector stderr"
test ! -e "$D/relative helper invoked"
test ! -e "$D/rejected relative selector output"
printf '#!/bin/sh\nexit 99\n' > "$D/non-executable zig"
chmod 644 "$D/non-executable zig"
if FTLZIG_ZIG="$D/non-executable zig" PATH="$D/fake bin:/usr/bin:/bin" FTLZIG_PIN_MARKER="$D/non-executable helper invoked" \
    "$ROOT/scripts/build.sh" "$D/rejected non-executable selector output" 2>"$D/non-executable helper stderr"; then
    echo 'build helper accepted a non-executable Zig selector' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q 'not executable' "$D/non-executable helper stderr"
test ! -e "$D/non-executable helper invoked"
test ! -e "$D/rejected non-executable selector output"
if FTLZIG_ZIG="$D/missing absolute zig" PATH="$D/fake bin:/usr/bin:/bin" FTLZIG_PIN_MARKER="$D/missing helper invoked" \
    "$ROOT/scripts/build.sh" "$D/rejected missing selector output" 2>"$D/missing helper stderr"; then
    echo 'build helper accepted a missing Zig selector' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q 'not executable' "$D/missing helper stderr"
test ! -e "$D/missing helper invoked"
test ! -e "$D/rejected missing selector output"
"$ROOT/scripts/build.sh" "$D/ftlzig"
ln -s "$FTLZIG_ZIG" "$D/build zig alias"
ZIG_LIB_DIR="$D/bogus ambient lib" FTLZIG_ZIG="$D/build zig alias" \
    "$ROOT/scripts/build.sh" "$D/symlink helper driver"
test -x "$D/symlink helper driver"
"$D/symlink helper driver" --version | grep -qx 'ftlzig 0.1.0-dev'
ln -s "$FTLZIG_ZIG" "$D/zig alias"
FTLZIG_ZIG="$D/zig alias" "$D/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe -o "$D/symlink-selected hello"
test -x "$D/symlink-selected hello"
"$D/symlink-selected hello" > "$D/symlink-selected stdout"
printf 'Hello from FTLZig!\n' > "$D/symlink-selected expected"
cmp "$D/symlink-selected expected" "$D/symlink-selected stdout"
"$ROOT/scripts/package.sh" "$D/ftlzig" "$D/package"
ARCHIVE="$D/package/ftlzig-linux-x86_64.tar.xz"
cp "$ARCHIVE" "$D/package before failed replacement"
mkdir -p "$D/failing bin"
cat > "$D/failing bin/tar" <<'SH'
#!/bin/sh
exit 23
SH
chmod +x "$D/failing bin/tar"
if PATH="$D/failing bin:/usr/bin:/bin" "$ROOT/scripts/package.sh" "$D/ftlzig" "$D/package" >"$D/package failure stdout" 2>"$D/package failure stderr"; then
    echo 'package helper unexpectedly accepted tar failure' >&2
    exit 1
fi
cmp "$D/package before failed replacement" "$ARCHIVE"
test -z "$(find "$D/package" -maxdepth 1 -name '.ftlzig-package.*' -print -quit)"
if "$ROOT/scripts/package.sh" "$D/missing binary" "$D/rejected package" >"$D/missing package stdout" 2>"$D/missing package stderr"; then
    echo 'package helper accepted a missing binary' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
test ! -e "$D/rejected package"
cmp "$D/package before failed replacement" "$ARCHIVE"
printf 'not an executable\n' > "$D/non-executable input"
if "$ROOT/scripts/package.sh" "$D/non-executable input" "$D/rejected non-executable package" >"$D/non-executable stdout" 2>"$D/non-executable stderr"; then
    echo 'package helper accepted a non-executable input' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
test ! -e "$D/rejected non-executable package"
cmp "$D/package before failed replacement" "$ARCHIVE"
ln -s "$D/ftlzig" "$D/executable symlink"
if "$ROOT/scripts/package.sh" "$D/executable symlink" "$D/rejected symlink package" >"$D/symlink package stdout" 2>"$D/symlink package stderr"; then
    echo 'package helper accepted a symlink input' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q 'executable regular file' "$D/symlink package stderr"
test ! -e "$D/rejected symlink package"
cmp "$D/package before failed replacement" "$ARCHIVE"
ln -s "$D/missing symlink target" "$D/dangling executable symlink"
if "$ROOT/scripts/package.sh" "$D/dangling executable symlink" "$D/rejected dangling symlink package" >"$D/dangling symlink stdout" 2>"$D/dangling symlink stderr"; then
    echo 'package helper accepted a dangling symlink input' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q 'executable regular file' "$D/dangling symlink stderr"
test ! -e "$D/rejected dangling symlink package"
cmp "$D/package before failed replacement" "$ARCHIVE"
MEMBERS=$(tar -tJf "$ARCHIVE" | sort)
EXPECTED_MEMBERS=$(printf 'README.md\nftlzig')
if [ "$MEMBERS" != "$EXPECTED_MEMBERS" ]; then
    echo "unexpected package root members: $MEMBERS" >&2
    exit 1
fi
tar -xJf "$ARCHIVE" -C "$D/unpacked"
cmp "$ROOT/README.md" "$D/unpacked/README.md"
"$D/unpacked/ftlzig" --version | grep -qx 'ftlzig 0.1.0-dev'
ln -s "$FTLZIG_ZIG" "$D/zig selector outside toolchain"
ZIG_LIB_DIR="$D/bogus ambient lib" FTLZIG_ZIG="$D/zig selector outside toolchain" \
    "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe -o "$D/symlink selected hello"
"$D/symlink selected hello" > "$D/symlink selected output"
printf 'Hello from FTLZig!\n' > "$D/symlink expected output"
cmp "$D/symlink expected output" "$D/symlink selected output"
cat > "$D/wrong version zig" <<'SH'
#!/bin/sh
if [ "$#" -eq 1 ] && [ "$1" = version ]; then
    echo 0.18.0
    exit 0
fi
echo invoked > "$FTLZIG_WRONG_VERSION_MARKER"
exit 99
SH
chmod +x "$D/wrong version zig"
if FTLZIG_ZIG="$D/wrong version zig" FTLZIG_WRONG_VERSION_MARKER="$D/wrong version invoked" \
    "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe \
    -o "$D/wrong version output" >"$D/wrong version stdout" 2>"$D/wrong version stderr"; then
    echo 'CLI accepted a mismatched Zig version' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q 'must be Zig 0.17.1' "$D/wrong version stderr"
test ! -e "$D/wrong version invoked"
test ! -e "$D/wrong version output"
if "$D/unpacked/ftlzig" --version unexpected >"$D/version stdout" 2>"$D/version stderr"; then
    echo 'version command accepted extra arguments' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q '^usage:' "$D/version stderr"
test ! -s "$D/version stdout"
if "$D/unpacked/ftlzig" unknown-command >"$D/command stdout" 2>"$D/command stderr"; then
    echo 'unknown command unexpectedly succeeded' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q '^usage:' "$D/command stderr"
test ! -s "$D/command stdout"
if FTLZIG_ZIG="$D/fake bin/zig" FTLZIG_PIN_MARKER="$D/driver fake invoked" \
    "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe \
    -o "$D/rejected driver compiler output" 2>"$D/driver fake version stderr"; then
    echo 'driver accepted a mismatched Zig version' >&2
    exit 1
fi
grep -q 'must be Zig 0.17.1' "$D/driver fake version stderr"
test ! -e "$D/driver fake invoked"
test ! -e "$D/rejected driver compiler output"
(
    cd "$D/case with spaces"
    FTLZIG_ZIG="$FTLZIG_ZIG" "$ROOT/scripts/build.sh" 'external driver'
    test -x 'external driver'
    "$ROOT/scripts/package.sh" 'external driver' 'external dist'
    test -f 'external dist/ftlzig-linux-x86_64.tar.xz'
    mkdir 'external unpack'
    tar -xJf 'external dist/ftlzig-linux-x86_64.tar.xz' -C 'external unpack'
    cmp "$ROOT/README.md" 'external unpack/README.md'
    test "$("./external unpack/ftlzig" --version)" = 'ftlzig 0.1.0-dev'
    ZIG_LIB_DIR="$D/bogus external lib" "./external unpack/ftlzig" build-exe \
        "$ROOT/examples/hello/main.zig" -O ReleaseSafe -o 'external hello safe'
    ZIG_LIB_DIR="$D/bogus external lib" "./external unpack/ftlzig" build-exe \
        "$ROOT/examples/hello/main.zig" -O ReleaseFast -o 'external hello fast'
    test -x 'external hello safe'
    test -x 'external hello fast'
    './external hello safe' > 'external hello safe stdout'
    './external hello fast' > 'external hello fast stdout'
    printf 'Hello from FTLZig!\n' > 'external hello expected'
    cmp 'external hello expected' 'external hello safe stdout'
    cmp 'external hello expected' 'external hello fast stdout'
)
if "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe -o "$D/extra args output" unexpected >"$D/extra args stdout" 2>"$D/extra args stderr"; then
    echo 'build command accepted a trailing argument' >&2
    exit 1
else
    status=$?
fi
test "$status" -eq 2
grep -q '^usage:' "$D/extra args stderr"
test ! -s "$D/extra args stdout"
test ! -e "$D/extra args output"
if FTLZIG_ZIG="$FTLZIG_ZIG" "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O Debug -o "$D/invalid mode output" 2>"$D/invalid mode stderr"; then
    echo 'unsupported optimization mode unexpectedly succeeded' >&2
    exit 1
else
    status=$?
fi
if [ "$status" -ne 2 ]; then
    echo "unsupported optimization mode exited with $status, expected 2" >&2
    exit 1
fi
grep -q '^usage:' "$D/invalid mode stderr"
test ! -e "$D/invalid mode output"
mkdir -p "$D/trap"
cat > "$D/trap/zig" <<'SH'
#!/bin/sh
echo invoked > "$FTLZIG_TRAP_MARKER"
exit 99
SH
chmod +x "$D/trap/zig"
if FTLZIG_ZIG=zig PATH="$D/trap:/usr/bin:/bin" FTLZIG_TRAP_MARKER="$D/path fallback marker" \
    "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe \
    -o "$D/path fallback output" 2>"$D/path fallback stderr"; then
    echo 'relative compiler selector unexpectedly succeeded' >&2
    exit 1
fi
grep -q FTLZIG_ZIG "$D/path fallback stderr"
test ! -e "$D/path fallback marker"
test ! -e "$D/path fallback output"
if FTLZIG_ZIG="$D/missing zig" PATH="$D/trap:/usr/bin:/bin" FTLZIG_TRAP_MARKER="$D/missing fallback marker" \
    "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe \
    -o "$D/missing fallback output" 2>"$D/missing selector stderr"; then
    echo 'missing absolute compiler unexpectedly succeeded' >&2
    exit 1
fi
grep -q FTLZIG_ZIG "$D/missing selector stderr"
test ! -e "$D/missing fallback marker"
test ! -e "$D/missing fallback output"
printf '#!/bin/sh\nexit 99\n' > "$D/non-executable zig"
chmod 644 "$D/non-executable zig"
if FTLZIG_ZIG="$D/non-executable zig" PATH="$D/trap:/usr/bin:/bin" FTLZIG_TRAP_MARKER="$D/non-executable fallback marker" \
    "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe \
    -o "$D/non-executable selector output" 2>"$D/non-executable selector stderr"; then
    echo 'non-executable compiler selector unexpectedly succeeded' >&2
    exit 1
fi
grep -q FTLZIG_ZIG "$D/non-executable selector stderr"
test ! -e "$D/non-executable fallback marker"
test ! -e "$D/non-executable selector output"
if env -i PATH="$D/trap:/usr/bin:/bin" FTLZIG_TRAP_MARKER="$D/unset fallback marker" \
    "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe \
    -o "$D/unset fallback output" 2>"$D/unset selector stderr"; then
    echo 'unset compiler selector unexpectedly succeeded' >&2
    exit 1
fi
grep -q FTLZIG_ZIG "$D/unset selector stderr"
test ! -e "$D/unset fallback marker"
test ! -e "$D/unset fallback output"
printf 'Hello from FTLZig!\n' > "$D/expected hello"
ZIG_LIB_DIR="$D/invalid ambient lib" "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseSafe -o "$D/installed hello safe"
ZIG_LIB_DIR="$D/invalid ambient lib" "$D/unpacked/ftlzig" build-exe "$ROOT/examples/hello/main.zig" -O ReleaseFast -o "$D/installed hello fast"
"$D/installed hello safe" > "$D/actual hello safe"
"$D/installed hello fast" > "$D/actual hello fast"
cmp "$D/expected hello" "$D/actual hello safe"
cmp "$D/expected hello" "$D/actual hello fast"

cat > "$D/case with spaces/main.zig" <<'ZIG'
const std = @import("std");
const builtin = @import("builtin");
pub fn main(init: std.process.Init) !void {
    const text = switch (builtin.optimize) {
        .ReleaseSafe => "hello-safe",
        .ReleaseFast => "hello-fast",
        else => @compileError("unexpected optimization mode"),
    };
    try std.Io.File.stdout().writeStreamingAll(init.io, text ++ "\n");
}
ZIG
"$D/unpacked/ftlzig" build-exe "$D/case with spaces/main.zig" -O ReleaseSafe -o "$D/case with spaces/safe output"
"$D/unpacked/ftlzig" build-exe "$D/case with spaces/main.zig" -O ReleaseFast -o "$D/case with spaces/fast output"
printf 'hello-safe\n' > "$D/expected safe"
printf 'hello-fast\n' > "$D/expected fast"
"$D/case with spaces/safe output" > "$D/actual safe"
"$D/case with spaces/fast output" > "$D/actual fast"
cmp "$D/expected safe" "$D/actual safe"
cmp "$D/expected fast" "$D/actual fast"

cat > "$D/case with spaces/broken.zig" <<'ZIG'
comptime { @compileError("ftlzig-regression-compile-failure"); }
ZIG
if "$D/unpacked/ftlzig" build-exe "$D/case with spaces/broken.zig" -O ReleaseSafe -o "$D/case with spaces/bad output" 2>"$D/compiler stderr"; then
    echo 'expected invalid source to fail compilation' >&2
    exit 1
fi
grep -q 'ftlzig-regression-compile-failure' "$D/compiler stderr"
test ! -e "$D/case with spaces/bad output"
echo 'offline bundle regression passed'
