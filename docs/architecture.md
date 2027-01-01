# Architecture

FTLZig is a small native Linux x86_64 command-line driver. It validates the requested operation and optimization mode, then launches the Zig executable selected by the absolute `FTLZIG_ZIG` environment variable. The driver resolves symlinked compiler selectors, uses the selected executable's paired `lib` directory, passes source and output paths as separate arguments, and inherits compiler stdout and stderr.

This preview delegates compilation to stock Zig 0.17.1 with `-target native -mcpu=native -fllvm -flld`. It adds no compiler backend, cache, network access, or upstream source. The lock file records the toolchain release, source commit, and archive digest used by the project.

The shell build helper compiles the driver. The packaging helper creates a relocatable xz-compressed tar archive containing only `ftlzig` and this repository's README at archive root, replacing the final archive only after successful creation. FTLC is a C/C++ compiler and a design/validation reference only; it is not a Zig backend or dependency.
