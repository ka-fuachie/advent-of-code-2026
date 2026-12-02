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

fn order(char: u8) u32 {
    return switch (char) {
        'r' => 0,
        'v' => 1,
        'b' => 2,
        'g' => 3,
        'y' => 4,
        'o' => 5,
        else => unreachable,
    };
}

const char_order_map = [_]u8{ 'r', 'v', 'b', 'g', 'y', 'o' };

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
    // const input = "vrvbvg";
    const data = @embedFile("../data/02.txt");
    const input = std.mem.trimEnd(u8, data, "\n");

    var map = std.mem.zeroes([6]u32);
    for (input) |char| {
        map[order(char)] += 1;
    }

    var last_char: u8 = 'r';
    var dist: u32 = 0;
    for (map, char_order_map) |amt, c| {
        if (amt == 0) continue;
        const curr: i32 = @intCast(pos(c));
        const prev: i32 = @intCast(pos(last_char));
        const d: u32 = @intCast(if (curr > prev) curr - prev else 6 + curr - prev);
        dist += d + 6 * (amt - 1);
        last_char = c;
    }

    return std.fmt.allocPrint(allocator, "{d}", .{dist});
}
