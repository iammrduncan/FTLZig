# Roadmap

## Current developer preview

The current build path uses stock Zig 0.17.1. It is intended to validate the repository workflow and provide a small native driver, not to claim new compiler functionality or faster compilation.

## Next milestone: opt-in patched Zig backend

A future milestone may add an explicitly opt-in patched Zig backend after a concrete compiler change is implemented and validated. It must retain stock Zig as a reference, report reproducible correctness results, and include one representative benchmark before any performance claim. FTLC may inform design and validation, but is a C/C++ compiler and is not the Zig backend or a runtime dependency.

Zig self-build workload admission, fx, and host-only TensorFold remain deferred. No new cache, release, or timing claim is part of this preview.
