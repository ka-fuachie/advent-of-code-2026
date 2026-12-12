const std = @import("std");

const @"01" = @import("solutions/01.zig");
const @"02" = @import("solutions/02.zig");
const @"03" = @import("solutions/03.zig");
const @"04" = @import("solutions/04.zig");
const @"05" = @import("solutions/05.zig");
const @"06" = @import("solutions/06.zig");
const @"07" = @import("solutions/07.zig");
const @"08" = @import("solutions/08.zig");
const @"09" = @import("solutions/09.zig");
const @"10" = @import("solutions/10.zig");
const @"11" = @import("solutions/11.zig");
const @"12" = @import("solutions/12.zig");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;

    const a1 = try @"12".part1(allocator);
    defer allocator.free(a1);
    // const a2 = try @"12".part2(allocator);
    // defer allocator.free(a2);

    std.debug.print("{s}\n", .{a1});
    // std.debug.print("{s}\n{s}\n", .{ a1, a2 });
}
