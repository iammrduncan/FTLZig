const std = @import("std");

fn usage(init: std.process.Init) noreturn {
    std.Io.File.stderr().writeStreamingAll(init.io, "usage: ftlzig --version | build-exe SOURCE -O ReleaseSafe|ReleaseFast -o OUTPUT\n") catch {};
    std.process.exit(2);
}

pub fn main(init: std.process.Init) !void {
    var it = std.process.Args.Iterator.init(init.minimal.args);
    _ = it.next();
    const first = it.next() orelse usage(init);
    if (std.mem.eql(u8, first, "--version")) {
        if (it.next() != null) usage(init);
        try std.Io.File.stdout().writeStreamingAll(init.io, "ftlzig 0.1.0-dev\n");
        return;
    }
    if (!std.mem.eql(u8, first, "build-exe")) usage(init);
    const source = it.next() orelse usage(init);
    const opt = it.next() orelse usage(init);
    const mode = it.next() orelse usage(init);
    const out_flag = it.next() orelse usage(init);
    const output = it.next() orelse usage(init);
    if (!std.mem.eql(u8, opt, "-O") or (!std.mem.eql(u8, mode, "ReleaseSafe") and !std.mem.eql(u8, mode, "ReleaseFast")) or !std.mem.eql(u8, out_flag, "-o") or it.next() != null) usage(init);
    const zig = init.environ_map.get("FTLZIG_ZIG") orelse {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: FTLZIG_ZIG must name an absolute Zig executable\n");
        std.process.exit(2);
    };
    if (zig.len == 0 or zig[0] != '/') {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: FTLZIG_ZIG must name an absolute Zig executable\n");
        std.process.exit(2);
    }
    const real_zig = std.Io.Dir.realPathFileAbsoluteAlloc(init.io, zig, init.gpa) catch {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: cannot resolve FTLZIG_ZIG; check the configured absolute path\n");
        std.process.exit(2);
    };
    defer init.gpa.free(real_zig);
    const lib = try std.fs.path.join(init.gpa, &.{ std.fs.path.dirname(real_zig) orelse return error.InvalidZigPath, "lib" });
    defer init.gpa.free(lib);
    var env = try init.environ_map.clone(init.gpa);
    defer env.deinit();
    try env.put("ZIG_LIB_DIR", lib);

    const version_argv = [_][]const u8{ real_zig, "version" };
    const version_result = std.process.run(init.gpa, init.io, .{ .argv = &version_argv, .environ_map = &env }) catch {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: cannot query FTLZIG_ZIG version\n");
        std.process.exit(2);
    };
    defer init.gpa.free(version_result.stdout);
    defer init.gpa.free(version_result.stderr);
    const version_ok = switch (version_result.term) { .exited => |code| code == 0, else => false };
    if (!version_ok or !std.mem.eql(u8, version_result.stdout, "0.17.1\n")) {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: FTLZIG_ZIG must be Zig 0.17.1\n");
        std.process.exit(2);
    }

    const emit_arg = try std.fmt.allocPrint(init.gpa, "-femit-bin={s}", .{output});
    defer init.gpa.free(emit_arg);
    const argv = [_][]const u8{ real_zig, "build-exe", "-target", "native", "-mcpu=native", "-fllvm", "-flld", "-O", mode, emit_arg, source };
    var child = std.process.spawn(init.io, .{ .argv = &argv, .environ_map = &env, .stdout = .inherit, .stderr = .inherit }) catch {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: cannot execute FTLZIG_ZIG; check the configured absolute path\n");
        std.process.exit(2);
    };
    const term = try child.wait(init.io);
    switch (term) { .exited => |code| if (code != 0) std.process.exit(code), else => std.process.exit(1) }
}
