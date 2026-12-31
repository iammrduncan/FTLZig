# Architecture

FTLZig is a small native Linux x86_64 command-line driver. It validates the requested operation and optimization mode, then launches the Zig executable selected by the absolute `FTLZIG_ZIG` environment variable. The driver passes the source and output paths as separate arguments and inherits compiler stdout and stderr.

This preview delegates compilation to stock Zig 0.17.1 with `-target native -mcpu=native -fllvm -flld`. It adds no compiler backend, cache, network access, or upstream source. The lock file records the toolchain release, source commit, and archive digest used by the project.

The shell build helper compiles the driver. The packaging helper creates a relocatable xz-compressed tar archive containing only `ftlzig` and this repository's README at archive root. FTLC is not a Zig backend or a dependency; it is relevant only as a design and validation reference.
