const std = @import("std");

const TREE = '#';
const GROUND = '.';

fn debugPrintSquare(height: usize, width: usize, row: usize, col: usize, offset: usize) void {
    std.debug.print("{d},{d} + {d} |{d},{d}|\n", .{ row, col, offset, height, width });
    for (0..height) |y| {
        for (0..width) |x| {
            const on_point = (x == col) and (y == row);
            const on_right = (x == col + offset) and (y == row);
            const on_bottom = (y == row + offset) and (x == col);
            const on_diag = (x == col + offset) and (y == row + offset);

            const c: u8 = if (on_point or on_right or on_bottom or on_diag) 'T' else 'G';
            std.debug.print("{c}", .{c});
        }
        std.debug.print("\n", .{});
    }
}

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const data = @embedFile("../data/03.txt");
    const input = std.mem.trimEnd(u8, data, "\n");
    // const input =
    //     \\#...#
    //     \\.....
    //     \\.....
    //     \\.....
    //     \\#...#
    // ;
    // const input =
    //     \\#####
    //     \\#####
    //     \\#####
    //     \\#####
    //     \\#####
    // ;
    // const input =
    //     \\#.#.#
    //     \\.....
    //     \\#.#.#
    //     \\.....
    //     \\#.#.#
    // ;

    var squares: u32 = 0;
    var lines = std.mem.splitScalar(u8, input, '\n');

    var list = std.ArrayList([]const u8).empty;
    defer list.deinit(allocator);

    while (lines.next()) |line| {
        try list.append(allocator, line);
    }

    const height = list.items.len;
    const width = list.items[0].len;
    for (list.items, 0..) |line, row| {
        if (row + 1 >= list.items.len) break;
        for (line, 0..) |cell, col| {
            if (col + 1 >= line.len) break;
            if (cell == GROUND) continue;

            const max_offset = @min(height - row, width - col);
            for (1..max_offset) |offset| {
                if (list.items[row][col + offset] == GROUND) continue;
                if (list.items[row + offset][col] == GROUND) continue;
                if (list.items[row + offset][col + offset] == GROUND) continue;
                squares += 1;
            }
        }
    }

    return std.fmt.allocPrint(allocator, "{d}\n", .{squares});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    // const data = @embedFile("../data/03.txt");
    // const input = std.mem.trimEnd(u8, data, "\n");

    // const input =
    //     \\#...#
    //     \\.....
    //     \\.....
    //     \\.....
    //     \\#...#
    // ;
    // const input =
    //     \\.#...
    //     \\....#
    //     \\.....
    //     \\#....
    //     \\...#.
    // ;
    const input =
        \\.#.
        \\#.#
        \\.#.
    ;

    var squares: u32 = 0;
    var lines = std.mem.splitScalar(u8, input, '\n');

    var list = std.ArrayList([]const u8).empty;
    defer list.deinit(allocator);

    while (lines.next()) |line| {
        try list.append(allocator, line);
    }

    const height = list.items.len;
    const width = list.items[0].len;
    for (list.items, 0..) |line, row| {
        if (row + 1 >= list.items.len) break;
        for (line, 0..) |cell, col| {
            if (col + 1 >= line.len) break;
            if (cell == GROUND) continue;

            const max_offset = @min(height - row, width - col);
            std.debug.print("row={d},col={d} - max {d}\n", .{ row, col, max_offset });
            for (0..col + 1) |r| {
                for (1..max_offset) |offset| {
                    std.debug.print("o {d}, max-r {d}\n", .{ offset, col + 1 });
                    if (row == 0 and col == 1 and r == 1) {
                        std.debug.print("-> {d},{d} = {c}\n", .{ row + r, col + offset - r, list.items[row + r][col + offset - r] });
                        std.debug.print("-> {d},{d} = {c}\n", .{ row + offset - r, col - r, if (col - r >= 0) list.items[row + offset - r][col - r] else '$' });
                        std.debug.print("-> {d},{d} = {c}\n", .{ row + offset, col + offset - 2 * r, if (col + offset - 2 * r >= 0) list.items[row + offset][col + offset - 2 * r] else '$' });
                    }
                    if (list.items[row + r][col + offset - r] == GROUND) continue;
                    if (col - r >= 0 and list.items[row + offset - r][col - r] == GROUND) continue;
                    if (col + offset - 2 * r >= 0 and list.items[row + offset][col + offset - 2 * r] == GROUND) continue;
                    squares += 1;
                }
            }
        }
    }

    return std.fmt.allocPrint(allocator, "{d}\n", .{squares});
}
