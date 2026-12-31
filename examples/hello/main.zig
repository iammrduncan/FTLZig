const std = @import("std");
const msg = @import("message.zig");
pub fn main(init: std.process.Init) !void {
    try std.Io.File.stdout().writeStreamingAll(init.io, msg.message ++ "\n");
}
