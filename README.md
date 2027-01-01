# FTLZig

FTLZig is a developer preview CLI for native Linux x86_64 that drives stock Zig 0.17.1. It is not a new compiler and makes no speedup claim.

## Install

With stock Zig 0.17.1 installed, build and package the driver offline:

```sh
export FTLZIG_ZIG=/absolute/path/to/zig
scripts/build.sh ./ftlzig
scripts/package.sh ./ftlzig ./dist
mkdir -p ./ftlzig-install
tar -xJf ./dist/ftlzig-linux-x86_64.tar.xz -C ./ftlzig-install
./ftlzig-install/ftlzig --version
```

The archive contains `ftlzig` and this README at its root. The packaging helper accepts only an executable regular file and rejects missing, non-executable, or symlink inputs. The helpers locate repository-owned inputs relative to themselves; relative binary and output paths remain relative to the caller's working directory.

## Quickstart

From the repository root, after extracting the bundle as above:

```sh
export FTLZIG_ZIG=/absolute/path/to/zig
./ftlzig-install/ftlzig build-exe examples/hello/main.zig -O ReleaseSafe -o hello
./hello
```

Expected output:

```text
Hello from FTLZig!
```

The example uses `examples/hello/main.zig` and `examples/hello/message.zig`. `ReleaseFast` is also supported; use a distinct output path for each mode.

## Stock reference

The driver invokes the configured stock compiler with arguments equivalent to:

```sh
/path/to/zig build-exe -target native -mcpu=native -fllvm -flld -O ReleaseSafe -femit-bin=hello examples/hello/main.zig
```

The version, source commit, and archive SHA-256 are recorded in `upstream/zig.lock`.

## Offline regression

Run the regression harness through `sh`; it directly executes both helper scripts, whose executable bits are part of the checked-in interface:

```sh
FTLZIG_ZIG=/absolute/path/to/zig sh tests/offline_bundle.sh
```

It checks the package contents and README identity, safe handling of invalid package inputs and archive-creation failure, compiler-version and selector validation, no PATH fallback, symlinked compiler selectors, malformed CLI commands, compiler diagnostic forwarding, and both hello optimization modes with spaced paths from an external working directory.

## Limitations

This preview supports Linux x86_64 and `ReleaseSafe`/`ReleaseFast`. `FTLZIG_ZIG` must be an absolute executable; the CLI does not search `PATH`. The CLI resolves the selected compiler's canonical path and uses its paired standard library rather than an inherited `ZIG_LIB_DIR`. It does not download dependencies, contain a patched backend, or make performance claims. FTLC is a C/C++ compiler and a design/validation reference only, not a Zig backend or dependency.

An opt-in patched Zig backend is future work; see [architecture](docs/architecture.md) and the [roadmap](docs/roadmap.md).
