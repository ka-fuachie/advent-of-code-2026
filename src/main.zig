const std = @import("std");

const @"01" = @import("./solutions/01.zig");

pub fn main() !void {
    var gpa = std.heap.SafeAllocator.init(std.heap.page_allocator, .{});
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const a1 = try @"01".part01(allocator);
    defer allocator.free(a1);
    const a2 = try @"01".part02(allocator);
    defer allocator.free(a2);

    std.debug.print("{s}\n{s}\n", .{ a1, a2 });
}
