const std = @import("std");

const Command = union(enum) { append: u32, multiply: u32, divide: u32, replace: [2]u8, octal, backspace };

fn parseButtons(allocator: std.mem.Allocator, input: []const u8, commands: *std.ArrayList(Command)) !void {
    var i: usize = 1;
    while (i < input.len) {
        switch (input[i]) {
            '0'...'9' => {
                if (input[i + 1] == ']') {
                    try commands.append(allocator, .{ .append = input[i] - '0' });
                    i += 4;
                } else {
                    try commands.append(allocator, .{ .replace = .{ input[i], input[i + 3] } });
                    i += 7;
                }
            },
            '*' => {
                try commands.append(allocator, .{ .multiply = input[i + 1] - '0' });
                i += 5;
            },
            '/' => {
                try commands.append(allocator, .{ .divide = input[i + 1] - '0' });
                i += 5;
            },
            'o' => {
                try commands.append(allocator, .octal);
                i += 6;
            },
            'b' => {
                try commands.append(allocator, .backspace);
                i += 7;
            },
            else => unreachable,
        }
    }
}

fn backtrack(allocator: std.mem.Allocator, n: u32, commands: std.ArrayList(Command), result: u32, set: *std.ArrayHashMapUnmanaged(u32, void, std.array_hash_map.AutoContext(u32), false)) !void {
    try set.put(allocator, result, {});

    if (n == 0) return;

    for (commands.items) |command| {
        switch (command) {
            .append => |val| try backtrack(allocator, n - 1, commands, result * 10 + val, set),
            .multiply => |val| try backtrack(allocator, n - 1, commands, result * val, set),
            .divide => |val| try backtrack(allocator, n - 1, commands, result / val, set),
            .replace => |val| {
                const str_result = try std.fmt.allocPrint(allocator, "{d}", .{result});
                defer allocator.free(str_result);

                _ = std.mem.replace(u8, str_result, val[0..1], val[1..2], str_result);
                const new_result = try std.fmt.parseInt(u32, str_result, 10);
                try backtrack(allocator, n - 1, commands, new_result, set);
            },
            .octal => {
                const octal_str_result = try std.fmt.allocPrint(allocator, "{o}", .{result});
                defer allocator.free(octal_str_result);

                const new_result = try std.fmt.parseInt(u32, octal_str_result, 10);
                try backtrack(allocator, n - 1, commands, new_result, set);
            },
            .backspace => try backtrack(allocator, n - 1, commands, result / 10, set),
        }
    }
}

fn backtrackInfinite(allocator: std.mem.Allocator, commands: std.ArrayList(Command), start_result: u32, set: *std.ArrayHashMapUnmanaged(u32, void, std.array_hash_map.AutoContext(u32), false)) !void {
    var stack = std.ArrayList(u32).empty;
    defer stack.deinit(allocator);

    try stack.append(allocator, start_result);

    var prev = stack.items.len;
    while (stack.pop()) |result| {
        if (result / 10_000 > 0) continue;
        if (set.contains(result)) continue;
        try set.put(allocator, result, {});

        prev = stack.items.len;
        for (commands.items) |command| {
            switch (command) {
                .append => |val| try stack.append(allocator, result * 10 + val),
                .multiply => |val| {
                    if (result == 0) continue;
                    try stack.append(allocator, result * val);
                },
                .divide => |val| {
                    if (result == 0) continue;
                    try stack.append(allocator, result / val);
                },
                .replace => |val| {
                    const str_result = try std.fmt.allocPrint(allocator, "{d}", .{result});
                    defer allocator.free(str_result);

                    _ = std.mem.replace(u8, str_result, val[0..1], val[1..2], str_result);
                    const new_result = try std.fmt.parseInt(u32, str_result, 10);

                    if (result == new_result) continue;
                    try stack.append(allocator, new_result);
                },
                .octal => {
                    const octal_str_result = try std.fmt.allocPrint(allocator, "{o}", .{result});
                    defer allocator.free(octal_str_result);

                    const new_result = try std.fmt.parseInt(u32, octal_str_result, 10);

                    if (result == new_result) continue;
                    try stack.append(allocator, new_result);
                },
                .backspace => {
                    if (result == 0) continue;
                    try stack.append(allocator, result / 10);
                },
            }
        }
    }
}

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const data = @embedFile("../data/05.txt");
    const input = std.mem.trimEnd(u8, data, "\n");
    // const input =
    //     \\[9] [*9] [/2] [1->9] [oct] [bksp]
    // ;

    var set = std.ArrayHashMapUnmanaged(u32, void, std.array_hash_map.AutoContext(u32), false).empty;
    defer set.deinit(allocator);

    var commands = std.ArrayList(Command).empty;
    defer commands.deinit(allocator);
    try parseButtons(allocator, input, &commands);

    try backtrack(allocator, 3, commands, 0, &set);

    var sum: u32 = 0;
    for (set.keys()) |val| {
        sum += val;
    }

    return std.fmt.allocPrint(allocator, "{d}", .{sum});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    const data = @embedFile("../data/05.txt");
    const input = std.mem.trimEnd(u8, data, "\n");
    // const input =
    //     \\[9] [*9] [/2] [1->9] [oct] [bksp]
    // ;

    var set = std.ArrayHashMapUnmanaged(u32, void, std.array_hash_map.AutoContext(u32), false).empty;
    defer set.deinit(allocator);

    var commands = std.ArrayList(Command).empty;
    defer commands.deinit(allocator);
    try parseButtons(allocator, input, &commands);

    try backtrackInfinite(allocator, commands, 0, &set);

    var sum: u32 = 0;
    for (set.keys()) |val| {
        sum += val;
    }

    return std.fmt.allocPrint(allocator, "{d}", .{sum});
}
