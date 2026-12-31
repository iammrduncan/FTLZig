# FTLZig

FTLZig is an early developer preview: a native Linux x86_64 command-line driver backed by stock Zig 0.17.1. It is not a new compiler or a compiler speedup.

## Install

Download `ftlzig-linux-x86_64.tar.xz` from a locally provided build artifact and extract it:

```sh
tar -xJf ftlzig-linux-x86_64.tar.xz
./ftlzig --version
```

The archive contains `ftlzig` and this README at its root. Building requires an already-installed Zig 0.17.1 toolchain; no network access is used by the build or package scripts. Set `FTLZIG_ZIG` to the absolute path of the Zig executable. The executable must have its matching Zig library files available in the usual relative installation layout.

## Quickstart

```sh
export FTLZIG_ZIG=/absolute/path/to/zig
./ftlzig build-exe examples/hello/main.zig -O ReleaseSafe -o hello
./hello
```

Expected output:

```text
Hello from FTLZig!
```

The example is intentionally split between `examples/hello/main.zig` and `examples/hello/message.zig`.

## Build and package this repository

With Zig 0.17.1 installed and `FTLZIG_ZIG` set:

```sh
scripts/build.sh ./ftlzig
scripts/package.sh ./ftlzig ./dist
```

The resulting archive is `dist/ftlzig-linux-x86_64.tar.xz`.

Run the CLI regression checks against a built driver with:

```sh
sh tests/driver_cli.sh ./ftlzig
```

## Stock reference

The driver invokes the selected stock compiler using:

```sh
/path/to/zig build-exe -target native -mcpu=native -fllvm -flld -O ReleaseSafe -femit-bin=hello examples/hello/main.zig
```

Use `ReleaseFast` instead of `ReleaseSafe` to request that optimization mode. Distinct output paths let both builds coexist. Compiler diagnostics are passed through unchanged. `upstream/zig.lock` records the pinned toolchain metadata.

## Limitations

This preview supports Linux x86_64 and the two named optimization modes only. It uses the host target and CPU settings, depends on stock Zig's bundled/runtime libraries, and does not introduce a Zig backend, cache, download mechanism, or performance claim. `FTLZIG_ZIG` must be absolute; the driver does not search `PATH`. FTLC is a C/C++ compiler and is neither a Zig backend nor a dependency.

See [architecture](docs/architecture.md) and the [roadmap](docs/roadmap.md) for implementation details and the opt-in patched Zig backend milestone.
