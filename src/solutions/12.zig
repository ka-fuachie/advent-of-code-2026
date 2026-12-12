const std = @import("std");

const RoomTemplate = struct {
    recursive_rows: std.ArrayList([]const u8),
    mundane_rows: std.ArrayList([]const u8),

    const Self = @This();

    pub fn init(recursive_rows: std.ArrayList([]const u8), mundane_rows: std.ArrayList([]const u8)) Self {
        return .{ .recursive_rows = recursive_rows, .mundane_rows = mundane_rows };
    }

    pub fn deinit(self: *Self, allocator: std.mem.Allocator) void {
        self.recursive_rows.deinit(allocator);
        self.mundane_rows.deinit(allocator);
    }
};

const RoomTemplatesParser = struct {
    const State = struct {
        input: []const u8,
        ptr: usize = 0,
        rows: ?usize = null,
        cols: ?usize = null,
        allocator: std.mem.Allocator,
    };

    const Error = error{
        EndOfInput,
    };

    pub fn parse(allocator: std.mem.Allocator, input: []const u8) !std.AutoHashMap(u8, RoomTemplate) {
        var state: State = .{ .input = input, .allocator = allocator };
        return parseRoomTemplates(&state);
    }

    pub fn parseRoomTemplates(state: *State) !std.AutoHashMap(u8, RoomTemplate) {
        var room_templates: std.AutoHashMap(u8, RoomTemplate) = .init(state.allocator);
        while (true) {
            const label, const room = parseRoomTemplate(state) catch |err| switch (err) {
                Error.EndOfInput => break,
                else => return err,
            };
            state.ptr += 1;
            try room_templates.put(label, room);
        }

        return room_templates;
    }

    pub fn parseRoomTemplate(state: *State) !struct { u8, RoomTemplate } {
        const label = try parseRoomTemplateHeader(state);
        state.ptr += 1;
        const recursive_rows = try parseRoomTemplateDiagram(state);
        state.ptr += 1;
        const mundane_rows = try parseRoomTemplateDiagram(state);
        state.ptr += 1;

        return .{ label, .init(recursive_rows, mundane_rows) };
    }

    pub fn parseRoomTemplateHeader(state: *State) !u8 {
        if (state.ptr > state.input.len - 1) return Error.EndOfInput;
        const label = state.input[state.ptr + 6];
        state.ptr += 10;
        return label;
    }

    pub fn parseRoomTemplateDiagram(state: *State) !std.ArrayList([]const u8) {
        var rows_data: std.ArrayList([]const u8) = .empty;
        if (state.rows) |rows| {
            try rows_data.ensureTotalCapacity(state.allocator, rows);
            for (0..rows) |_| {
                const row_data = parseRoomTemplateDiagramRow(state);
                rows_data.appendAssumeCapacity(row_data);
            }
        } else {
            while (state.input[state.ptr] != '\n') {
                const row_data = parseRoomTemplateDiagramRow(state);
                try rows_data.append(state.allocator, row_data);
            }

            state.rows = rows_data.items.len;
        }

        return rows_data;
    }

    pub fn parseRoomTemplateDiagramRow(state: *State) []const u8 {
        var row: []const u8 = undefined;
        if (state.cols) |cols| {
            row = state.input[state.ptr .. state.ptr + cols];
        }

        for (state.input[state.ptr..], state.ptr..) |c, i| {
            if (c == '\n') {
                row = state.input[state.ptr..i];
                break;
            }
        }

        state.cols = row.len;
        state.ptr += row.len + 1;
        return row;
    }
};

fn bfs(
    allocator: std.mem.Allocator,
    start: anytype,
    context: anytype,
    comptime isSolution: fn (ctx: @TypeOf(context), curr: @TypeOf(start)) bool,
    comptime populateNeighbours: fn (ctx: @TypeOf(context), curr: @TypeOf(start), output: *std.ArrayList(@TypeOf(start))) anyerror!void,
    queue: *std.Deque(struct { item: @TypeOf(start), distance: u64 }),
    visited: *std.AutoHashMap(@TypeOf(start), void),
) !?u64 {
    const Item = @TypeOf(start);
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

const MapRoomPosition = struct {
    room: u8,
    pos: [2]usize,
    depth: usize,
};

fn getFewestStepsFromLeftToRight(allocator: std.mem.Allocator, rooms: std.AutoHashMap(u8, RoomTemplate), start: u8, depth: usize, cache: *std.AutoHashMap(MapRoomPosition, struct { u64, MapRoomPosition })) !?struct { u64, MapRoomPosition } {
    _ = allocator; // autofix
    _ = cache; // autofix
    var min: ?struct { u64, MapRoomPosition } = null;

    const room = rooms.get(start) orelse unreachable;
    _ = room; // autofix
    if (depth == 0) {
      bfs
    } else {}

    return min;
}

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    // const input = @embedFile("../data/11.txt");
    const input =
        \\Room "T":
        \\
        \\92tt9
        \\2929t
        \\TTt2T
        \\ttt29
        \\99t9t
        \\
        \\##.##
        \\##..#
        \\..#..
        \\#...#
        \\##.##
        \\
        \\
        \\Room "t":
        \\
        \\t9tt9
        \\9t2tt
        \\t9t9t
        \\tt22t
        \\9tt29
        \\
        \\##.##
        \\##..#
        \\..#..
        \\#..##
        \\##.##
        \\
        \\
        \\Room "9":
        \\
        \\92229
        \\ttt9t
        \\t2ttt
        \\t9t29
        \\9tt9t
        \\
        \\##.##
        \\###.#
        \\..#..
        \\#.###
        \\##.##
        \\
        \\
        \\Room "2":
        \\
        \\92299
        \\222t2
        \\222t2
        \\9t222
        \\29229
        \\
        \\##.##
        \\#..##
        \\..#..
        \\##..#
        \\##.##
        \\
    ;

    var room_templates = try RoomTemplatesParser.parse(allocator, input);
    defer {
        var it = room_templates.valueIterator();
        while (it.next()) |room_template| {
            room_template.deinit(allocator);
        }
        room_templates.deinit();
    }

    const steps, const position = try getFewestStepsFromLeftToRight(allocator, room_templates, 'T', 1, &.init(allocator));
    std.debug.print("{any}\n", .{position});

    return std.fmt.allocPrint(allocator, "{d}", .{steps});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/11.txt");

    _ = input;

    return std.fmt.allocPrint(allocator, "{d}", .{0});
}
