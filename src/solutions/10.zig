const std = @import("std");

const Tile = enum { path, crystal, robot, shelter };

fn bfs(
    allocator: std.mem.Allocator,
    start: anytype,
    context: anytype,
    comptime isSolution: fn (ctx: @TypeOf(context), curr: @TypeOf(start)) bool,
    comptime populateNeighbours: fn (ctx: @TypeOf(context), curr: @TypeOf(start), output: *std.ArrayList(@TypeOf(start))) anyerror!void,
) !?u32 {
    const Item = @TypeOf(start);
    var queue: std.Deque(struct { item: Item, distance: u32 }) = .empty;
    defer queue.deinit(allocator);
    var visited: std.AutoHashMap(Item, void) = .init(allocator);
    defer visited.deinit();
    var neighbours: std.ArrayList(Item) = .empty;
    defer neighbours.deinit(allocator);

    try queue.pushBack(allocator, .{ .item = start, .distance = 0 });

    while (queue.popFront()) |record| {
        if (visited.contains(record.item)) continue;
        try visited.put(record.item, {});

        if (isSolution(context, record.item)) return record.distance;

        try populateNeighbours(context, record.item, &neighbours);
        for (neighbours.items) |n| {
            if (visited.contains(n)) continue;
            try queue.pushBack(allocator, .{ .item = n, .distance = record.distance + 1 });
        }
        neighbours.clearRetainingCapacity();
    }

    return null;
}

const Map = struct {
    data: std.ArrayList(Tile),
    rows: usize,
    cols: usize,
    robot_positions: std.ArrayList(usize),
    shelter_positions: std.ArrayList(usize),
    allocator: std.mem.Allocator,

    const Self = @This();
    const Error = error{ InvalidRobotPosition, InvalidTile };

    fn parseAll(allocator: std.mem.Allocator, input: []const u8) !std.ArrayList(Map) {
        var maps: std.ArrayList(Map) = .empty;

        var i: usize = 0;
        while (i < input.len) {
            const map: Map = try .init(allocator, input[i..]);
            try maps.append(allocator, map);
            i += map.data.items.len + map.rows + 1;
        }

        return maps;
    }

    pub fn init(allocator: std.mem.Allocator, input: []const u8) !Self {
        var data: std.ArrayList(Tile) = .empty;
        var rows: usize = 0;
        var cols: usize = 0;
        var robot_positions: std.ArrayList(usize) = .empty;
        var shelter_positions: std.ArrayList(usize) = .empty;

        for (input, 0..) |char, i| {
            switch (char) {
                '.' => try data.append(allocator, .path),
                '#' => try data.append(allocator, .crystal),
                '@' => {
                    try robot_positions.append(allocator, data.items.len);
                    try data.append(allocator, .robot);
                },
                'S' => {
                    try shelter_positions.append(allocator, data.items.len);
                    try data.append(allocator, .shelter);
                },
                '\n' => {
                    if (i > 0 and input[i - 1] == '\n') break;

                    rows += 1;
                    if (cols == 0) cols = i;
                },
                else => unreachable,
            }
        }

        return .{ .data = data, .rows = rows, .cols = cols, .robot_positions = robot_positions, .shelter_positions = shelter_positions, .allocator = allocator };
    }

    pub fn deinit(self: *Self) void {
        self.data.deinit(self.allocator);
        self.robot_positions.deinit(self.allocator);
        self.shelter_positions.deinit(self.allocator);
    }

    pub fn debugPrint(self: *Self, highlight: ?std.AutoHashMap(usize, void)) void {
        std.debug.print("items: {d}, rows: {d}, cols: {d}\n", .{ self.data.items.len, self.rows, self.cols });
        for (self.data.items, 0..) |tile, i| {
            const should_highlight = if (highlight) |h_set| h_set.contains(i) else false;
            if (should_highlight) std.debug.print("\x1b[7m", .{});
            switch (tile) {
                .path => std.debug.print("*", .{}),
                .crystal => std.debug.print("#", .{}),
                .robot => std.debug.print("@", .{}),
                .shelter => std.debug.print("S", .{}),
            }
            if (should_highlight) std.debug.print("\x1b[0m", .{});
            if (i % self.cols == self.cols - 1) {
                std.debug.print("\n", .{});
            }
        }
    }

    fn isShelterTile(self: *Self, tile_position: usize) bool {
        return self.data.items[tile_position] == .shelter;
    }

    fn populateNeighbours(self: *Self, position: usize, neighbours: *std.ArrayList(usize)) !void {
        return switch (self.data.items[position]) {
            .crystal => Self.Error.InvalidTile,
            .path, .robot, .shelter => {
                const is_top = position / self.cols == 0;
                const is_bottom = position / self.cols == self.rows - 1;
                const is_left = position % self.cols == 0;
                const is_right = position % self.cols == self.cols - 1;

                if (!is_top and self.data.items[position - self.cols] != .crystal) {
                    try neighbours.append(self.allocator, position - self.cols);
                }
                if (!is_bottom and self.data.items[position + self.cols] != .crystal) {
                    try neighbours.append(self.allocator, position + self.cols);
                }
                if (!is_left and self.data.items[position - 1] != .crystal) {
                    try neighbours.append(self.allocator, position - 1);
                }
                if (!is_right and self.data.items[position + 1] != .crystal) {
                    try neighbours.append(self.allocator, position + 1);
                }
            },
        };
    }

    pub fn findMinimumDistanceFromRobotToClosestShelter(self: *Self, robot_position: usize) !?u32 {
        const is_valid_position = for (self.robot_positions.items) |pos| {
            if (pos == robot_position) break true;
        } else false;

        if (!is_valid_position) return Self.Error.InvalidRobotPosition;

        return try bfs(
            self.allocator,
            robot_position,
            self,
            isShelterTile,
            populateNeighbours,
        );
    }
};

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/10.txt");
    // const input =
    //     \\###################
    //     \\#@#...#@....#@....#
    //     \\#.#.#.#.###.#.#####
    //     \\#...#.#.#.#.#.#...#
    //     \\#.#####.#.#.#.#.#.#
    //     \\#....S#...#S#...#S#
    //     \\###################
    //     \\
    //     \\#########################
    //     \\#@..#.#@....#@..#.#@....#
    //     \\#.###.#.#####.#.#.#####.#
    //     \\#.....#.#...#.#.#.#.#...#
    //     \\#####.#.#.###.###.#.#.###
    //     \\#....S#....S#....S#....S#
    //     \\#########################
    //     \\
    //     \\#########################
    //     \\#@..#...#@....#.#@......#
    //     \\#.#.#.#.#.#####.#.#.#####
    //     \\#.#...#.#.#.....#.#.....#
    //     \\#.#######.#.###.#.#####.#
    //     \\#...#...#.#...#.#.#...#.#
    //     \\#.#.#.###.###.#.#.###.#.#
    //     \\#.#....S#.....#S#...#..S#
    //     \\#########################
    //     \\
    // ;
    // const imput =
    //     \\###
    //     \\#.#
    //     \\###
    //     \\
    //     \\###
    //     \\#.#
    //     \\###
    //     \\
    //     \\###
    //     \\#.#
    //     \\###
    //     \\
    //     \\###
    //     \\#.#
    //     \\###
    //     \\
    // ;

    var maps = try Map.parseAll(allocator, input);
    defer {
        for (maps.items) |*map| map.deinit();
        maps.deinit(allocator);
    }

    var mul: u64 = 1;
    for (maps.items) |*map| {
        var total: u32 = 0;
        for (map.robot_positions.items) |pos| {
            const dist = try map.findMinimumDistanceFromRobotToClosestShelter(pos) orelse unreachable;
            total += dist;
        }
        mul *= total;
    }

    return std.fmt.allocPrint(allocator, "{d}", .{mul});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/10.txt");

    _ = input;

    return std.fmt.allocPrint(allocator, "0", .{});
}
