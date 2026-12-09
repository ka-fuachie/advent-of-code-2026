const std = @import("std");

const Trace = enum {
    obstruction,
    damaged,

    top_down,
    left_right,

    down_right,
    down_left,
    top_right,
    top_left,
};

const Neighbour = enum {
    top,
    bottom,
    left,
    right,

    top_left,
    top_right,
    bottom_left,
    bottom_right,
};

const Board = struct {
    data: std.ArrayList(Trace),
    rows: usize,
    cols: usize,
    allocator: std.mem.Allocator,

    const Self = @This();

    pub fn init(allocator: std.mem.Allocator, input: []const u8) !Self {
        var data: std.ArrayList(Trace) = .empty;
        var rows: usize = 0;
        var cols: usize = 0;

        for (input, 0..) |char, i| {
            switch (char) {
                '#' => try data.append(allocator, .obstruction),
                '.' => try data.append(allocator, .damaged),

                '|' => try data.append(allocator, .top_down),
                '-' => try data.append(allocator, .left_right),

                'F' => try data.append(allocator, .down_right),
                '7' => try data.append(allocator, .down_left),
                'L' => try data.append(allocator, .top_right),
                'J' => try data.append(allocator, .top_left),

                '\n' => {
                    rows += 1;
                    if (cols == 0) cols = i;
                },

                else => unreachable,
            }
        }

        return Board{ .data = data, .rows = rows, .cols = cols, .allocator = allocator };
    }

    pub fn deinit(self: *Self) void {
        self.data.deinit(self.allocator);
    }

    pub fn debugPrint(self: *Self) void {
        for (self.data.items, 0..) |trace, i| {
            const char: u8 = switch (trace) {
                .obstruction => '#',
                .damaged => '*',
                .top_down => '|',
                .left_right => '-',
                .top_left => 'J',
                .top_right => 'L',
                .down_left => '7',
                .down_right => 'F',
            };

            std.debug.print("{c}", .{char});
            if (i % self.cols == self.cols - 1) {
                std.debug.print("\n", .{});
            }
        }
    }

    pub fn getNeighbour(self: *Self, i: usize, target: Neighbour) ?Trace {
        const is_top = i / self.cols == 0;
        const is_bottom = i / self.cols == self.rows - 1;
        const is_left = i % self.cols == 0;
        const is_right = i % self.cols == self.cols - 1;

        const target_i = switch (target) {
            .top => if (!is_top) i - self.cols else null,
            .bottom => if (!is_bottom) i + self.cols else null,
            .left => if (!is_left) i - 1 else null,
            .right => if (!is_right) i + 1 else null,

            .top_left => if (!is_top and !is_left) i - self.cols - 1 else null,
            .top_right => if (!is_top and !is_right) i - self.cols + 1 else null,
            .bottom_left => if (!is_bottom and !is_left) i + self.cols - 1 else null,
            .bottom_right => if (!is_bottom and !is_right) i + self.cols + 1 else null,
        };

        return if (target_i) |j| self.data.items[j] else null;
    }

    pub fn repairPartially(self: *Self) void {
        var check: bool = true;
        while (check) {
            check = false;
            for (self.data.items, 0..) |trace, i| {
                switch (trace) {
                    .damaged => {
                        const top = self.getNeighbour(i, .top);
                        const bottom = self.getNeighbour(i, .bottom);
                        const left = self.getNeighbour(i, .left);
                        const right = self.getNeighbour(i, .right);

                        const is_top_obstructed = top == null or top == .obstruction or top == .left_right or top == .top_left or top == .top_right;
                        const is_bottom_obstructed = bottom == null or bottom == .obstruction or bottom == .left_right or bottom == .down_left or bottom == .down_right;
                        const is_left_obstructed = left == null or left == .obstruction or left == .top_down or left == .top_left or left == .down_left;
                        const is_right_obstructed = right == null or right == .obstruction or right == .top_down or right == .top_right or right == .down_right;

                        const is_top_connectable = top == .top_down or top == .down_left or top == .down_right;
                        const is_bottom_connectable = bottom == .top_down or bottom == .top_left or bottom == .top_right;
                        const is_left_connectable = left == .left_right or left == .down_right or left == .top_right;
                        const is_right_connectable = right == .left_right or right == .top_left or right == .down_left;

                        // Obstructed
                        if (is_top_obstructed and is_left_obstructed) {
                            self.data.items[i] = .down_right;
                        } else if (is_top_obstructed and is_right_obstructed) {
                            self.data.items[i] = .down_left;
                        } else if (is_bottom_obstructed and is_left_obstructed) {
                            self.data.items[i] = .top_right;
                        } else if (is_bottom_obstructed and is_right_obstructed) {
                            self.data.items[i] = .top_left;
                        } else if (is_left_obstructed and is_right_obstructed) {
                            self.data.items[i] = .top_down;
                        } else if (is_top_obstructed and is_bottom_obstructed) {
                            self.data.items[i] = .left_right;
                        }
                        // Connectables
                        else if (is_bottom_connectable and is_right_connectable) {
                            self.data.items[i] = .down_right;
                        } else if (is_bottom_connectable and is_left_connectable) {
                            self.data.items[i] = .down_left;
                        } else if (is_top_connectable and is_right_connectable) {
                            self.data.items[i] = .top_right;
                        } else if (is_top_connectable and is_left_connectable) {
                            self.data.items[i] = .top_left;
                        } else if (is_top_connectable and is_bottom_connectable) {
                            self.data.items[i] = .top_down;
                        } else if (is_left_connectable and is_right_connectable) {
                            self.data.items[i] = .left_right;
                        }
                        //
                        else {
                            continue;
                        }

                        check = true;
                    },
                    else => continue,
                }
            }
        }
    }

    pub fn repairFully(self: *Self) void {
        _ = self; // autofix
    }

    fn getPositionFactor(self: *Self, i: usize) usize {
        return 1 + (i / self.cols) + 1000 * (i % self.cols);
    }

    fn getPrintTime(self: *Self, i: usize) usize {
        const baseTime: u32 = switch (self.data.items[i]) {
            .obstruction, .damaged => 0,
            .top_down => 2,
            .left_right => 3,
            .down_right => 5,
            .down_left => 7,
            .top_right => 11,
            .top_left => 13,
        };

        return baseTime * self.getPositionFactor(i);
    }

    fn getTotalPrintTime(self: *Self) usize {
        var total: usize = 0;
        for (0..self.data.items.len) |i| {
            total += self.getPrintTime(i);
        }
        return total;
    }
};

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/09.txt");
    // const input =
    //     \\...#..
    //     \\......
    //     \\F...F.
    //     \\L..7..
    //     \\......
    //     \\...#..
    //     \\
    // ;
    // const input =
    //     \\..........
    //     \\.|.F..|...
    //     \\..|....-..
    //     \\...L.F-..J
    //     \\L...#...-.
    //     \\.....-...|
    //     \\..7#L..|..
    //     \\|.........
    //     \\..||..-.-.
    //     \\..........
    //     \\
    // ;

    var board: Board = try .init(allocator, input);
    defer board.deinit();

    board.repairPartially();

    return std.fmt.allocPrint(allocator, "{d}", .{board.getTotalPrintTime()});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    // const input = @embedFile("../data/09.txt");
    const input =
        \\...#..
        \\......
        \\F...F.
        \\L..7..
        \\......
        \\...#..
        \\
    ;
    // const input =
    //     \\..........
    //     \\.|.F..|...
    //     \\..|....-..
    //     \\...L.F-..J
    //     \\L...#...-.
    //     \\.....-...|
    //     \\..7#L..|..
    //     \\|.........
    //     \\..||..-.-.
    //     \\..........
    //     \\
    // ;

    var board: Board = try .init(allocator, input);
    defer board.deinit();

    board.repairPartially();
    board.repairFully();
    board.debugPrint();

    return std.fmt.allocPrint(allocator, "{d}", .{board.getTotalPrintTime()});
}
