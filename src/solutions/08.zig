const std = @import("std");

fn parseInput(allocator: std.mem.Allocator, input: []const u8) !struct { std.ArrayList(u8), usize, usize } {
    var i: usize = 6; // start of seed string
    var buf_start: usize = i;

    while (input[i] != '\n') : (i += 1) {}
    var str_list = std.ArrayList(u8).empty;
    try str_list.appendSlice(allocator, input[buf_start..i]);

    i += 17; // start of password start num
    buf_start = i;
    while (input[i] != '\n') : (i += 1) {}
    const p_start = try std.fmt.parseInt(usize, input[buf_start..i], 10);

    i += 18; // start of password len num
    buf_start = i;
    while (input[i] != '\n') : (i += 1) {}
    const p_len = try std.fmt.parseInt(usize, input[buf_start..i], 10);

    return .{ str_list, p_start, p_len };
}

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/08.txt");

    // const input =
    //     \\Seed: abcde
    //     \\Password start: 60
    //     \\Password length: 8
    //     \\
    // ;

    var str_list, const p_start, const p_len = try parseInput(allocator, input);
    defer str_list.deinit(allocator);

    var i: usize = 0;
    while (str_list.items.len < p_start + p_len) : (i += 1) {
        const next_start = str_list.items.len;
        try str_list.appendSlice(allocator, str_list.items[i .. 2 * i + 1]);
        std.mem.reverse(u8, str_list.items[next_start..]);
    }

    const password = str_list.items[p_start - 1 .. p_start - 1 + p_len];
    return std.fmt.allocPrint(allocator, "{s}", .{password});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/07.zig");
    _ = input;

    return std.fmt.allocPrint(allocator, "{}", .{});
}
