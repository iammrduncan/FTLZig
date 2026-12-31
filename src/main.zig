const std = @import("std");

pub fn main(init: std.process.Init) !void {
    var it = std.process.Args.Iterator.init(init.minimal.args);
    _ = it.next() orelse return usage(init.io);
    const command = it.next() orelse return usage(init.io);
    if (std.mem.eql(u8, command, "--version")) {
        if (it.next() != null) return usage(init.io);
        try std.Io.File.stdout().writeStreamingAll(init.io, "ftlzig 0.1.0-dev\n");
        return;
    }
    if (!std.mem.eql(u8, command, "build-exe")) return usage(init.io);
    const source = it.next() orelse return usage(init.io);
    var mode: ?[:0]const u8 = null;
    var output: ?[:0]const u8 = null;
    while (it.next()) |arg| {
        if (std.mem.eql(u8, arg, "-O")) {
            mode = it.next() orelse return usage(init.io);
        } else if (std.mem.eql(u8, arg, "-o")) {
            output = it.next() orelse return usage(init.io);
        } else return usage(init.io);
    }
    const opt = mode orelse return usage(init.io);
    const out = output orelse return usage(init.io);
    if (!std.mem.eql(u8, opt, "ReleaseSafe") and !std.mem.eql(u8, opt, "ReleaseFast")) return usage(init.io);
    const zig = init.environ_map.get("FTLZIG_ZIG") orelse {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: FTLZIG_ZIG must name an absolute Zig executable\n");
        return error.InvalidTool;
    };
    if (zig.len == 0 or zig[0] != '/') {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: FTLZIG_ZIG must name an absolute Zig executable\n");
        return error.InvalidTool;
    }
    const allocator = init.gpa;
    const emit = try std.fmt.allocPrint(allocator, "-femit-bin={s}", .{out});
    defer allocator.free(emit);
    const argv = [_][]const u8{ zig, "build-exe", "-target", "native", "-mcpu=native", "-fllvm", "-flld", "-O", opt, emit, source };
    var child = std.process.spawn(init.io, .{ .argv = &argv, .stdin = .inherit, .stdout = .inherit, .stderr = .inherit, .environ_map = init.environ_map }) catch {
        try std.Io.File.stderr().writeStreamingAll(init.io, "ftlzig: unable to execute FTLZIG_ZIG; check the configured absolute path\n");
        return error.InvalidTool;
    };
    const term = try child.wait(init.io);
    switch (term) {
        .exited => |code| if (code != 0) std.process.exit(code),
        else => std.process.exit(1),
    }
}

fn usage(io: std.Io) error{InvalidArguments} {
    std.Io.File.stderr().writeStreamingAll(io, "usage: ftlzig --version | build-exe SOURCE -O ReleaseSafe|ReleaseFast -o OUTPUT\n") catch {};
    return error.InvalidArguments;
}
