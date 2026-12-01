const std = @import("std");

const @"01" = @import("./solutions/01.zig");

pub fn main() !void {
    var gpa = std.heap.SafeAllocator.init(std.heap.page_allocator, .{});
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const a01 = try @"01".part01(allocator);
    defer allocator.free(a01);

    std.debug.print("{s}\n", .{a01});
}
