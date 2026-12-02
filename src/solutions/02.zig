const std = @import("std");

fn pos(char: u8) u32 {
    return switch (char) {
        'r' => 0,
        'o' => 1,
        'y' => 2,
        'g' => 3,
        'b' => 4,
        'v' => 5,
        else => unreachable,
    };
}

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    // const input = "obbvb";
    // const input = "roygbv";
    const data = @embedFile("../data/02.txt");
    const input = std.mem.trimEnd(u8, data, "\n");

    var dist: u32 = pos(input[0]);
    if (dist == 0) dist = 6;
    for (input, 0..) |char, i| {
        if (i == 0) continue;
        const curr: i32 = @intCast(pos(char));
        const prev: i32 = @intCast(pos(input[i - 1]));
        const d: u32 = @intCast(if (curr > prev) curr - prev else 6 + curr - prev);
        dist += d;
    }

    return std.fmt.allocPrint(allocator, "{d}", .{dist});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    _ = allocator;
    return "";
}
