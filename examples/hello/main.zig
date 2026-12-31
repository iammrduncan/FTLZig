const std = @import("std");
const message = @import("message.zig").message;

pub fn main(init: std.process.Init) !void {
    try std.Io.File.stdout().writeStreamingAll(init.io, message ++ "\n");
}
