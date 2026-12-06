const std = @import("std");

fn LeanSet(comptime T: type) type {
    const Context = if (T == []u8 or T == []const u8) std.array_hash_map.StringContext else std.array_hash_map.AutoContext(T);
    const store_hash = (T == []const u8 or T == []u8);
    return std.ArrayHashMapUnmanaged(T, void, Context, store_hash);
}

fn SetGraph(comptime T: type) type {
    return if (T == []u8 or T == []const u8) std.StringHashMap(LeanSet(T)) else std.AutoHashMap(T, LeanSet(T));
}

fn ListGraph(comptime T: type) type {
    return if (T == []u8 or T == []const u8) std.StringHashMap([]T) else std.AutoHashMap(T, []T);
}

const GraphStrategy = enum { depth_first, breadth_first };

fn ListGraphDataType(comptime T: type) type {
    return union(GraphStrategy) {
        depth_first: std.ArrayList(T),
        breadth_first: std.Deque(T),

        const Self = @This();

        pub fn init(strategy: GraphStrategy) Self {
            return switch (strategy) {
                .depth_first => .{ .depth_first = std.ArrayList(T).empty },
                .breadth_first => .{ .breadth_first = std.Deque(T).empty },
            };
        }

        pub fn deinit(self: *Self, allocator: std.mem.Allocator) void {
            switch (self.*) {
                .depth_first => |*stack| stack.deinit(allocator),
                .breadth_first => |*queue| queue.deinit(allocator),
            }
        }

        pub fn push(self: *Self, allocator: std.mem.Allocator, value: T) !void {
            switch (self.*) {
                .depth_first => |*stack| try stack.append(allocator, value),
                .breadth_first => |*queue| try queue.pushBack(allocator, value),
            }
        }

        pub fn pop(self: *Self) ?T {
            return switch (self.*) {
                .depth_first => |*stack| stack.pop(),
                .breadth_first => |*queue| queue.popFront(),
            };
        }
    };
}

fn ListGraphIterator(comptime T: type, comptime Context: type) type {
    return struct {
        fn alwaysVisit(self: *ListGraphIterator(T, Context), node: u8) bool {
            _ = self;
            _ = node;
            return true;
        }

        graph: *const ListGraph(T),
        data_type: ListGraphDataType(T),
        isValid: *const fn (self: *ListGraphIterator(T, Context), ctx: Context, node: T) bool,
        context: Context,
        allocator: std.mem.Allocator,

        visited: LeanSet(T) = .empty,

        pub fn deinit(self: *ListGraphIterator(T, Context)) void {
            self.data_type.deinit(self.allocator);
            self.visited.deinit(self.allocator);
            self.* = undefined;
        }

        pub fn next(self: *ListGraphIterator(T, Context)) !?T {
            while (self.data_type.pop()) |node| {
                if (self.visited.contains(node)) continue;
                try self.visited.put(self.allocator, node, {});

                const is_valid = self.isValid(self, self.context, node);
                if (!is_valid) continue;
                for (self.graph.get(node).?) |child_node| {
                    if (self.visited.contains(child_node)) continue;
                    try self.data_type.push(self.allocator, child_node);
                }

                return node;
            }

            return null;
        }
    };
}

const Grid = struct {
    graph: ListGraph([]const u8),
    corner_set: LeanSet([]const u8),
    allocator: std.mem.Allocator,

    pub const Error = error{
        InvalidNode,
        NotBorderNode,
        NotEdgeNode,
    };

    pub fn init(allocator: std.mem.Allocator, input: []const u8) !Grid {
        var temp_graph = SetGraph([]const u8).init(allocator);
        defer temp_graph.deinit();
        defer {
            var values = temp_graph.valueIterator();
            while (values.next()) |value| {
                value.deinit(allocator);
            }
        }

        var corner_set = LeanSet([]const u8).empty;

        var curr_node: ?[]const u8 = null;
        var buf_start: usize = 0;

        for (input, 0..) |char, i| {
            switch (char) {
                '0'...'9' => {},
                '-' => {
                    curr_node = input[buf_start..i];
                    buf_start = i + 1;
                },
                ',', '\n' => {
                    if (curr_node) |node| {
                        const child = input[buf_start..i];
                        buf_start = i + 1;

                        const list = try temp_graph.getOrPut(node);
                        if (!list.found_existing) list.value_ptr.* = .empty;

                        const child_list = try temp_graph.getOrPut(child);
                        if (!child_list.found_existing) child_list.value_ptr.* = .empty;

                        try temp_graph.getPtr(node).?.put(allocator, child, {});
                        try temp_graph.getPtr(child).?.put(allocator, node, {});

                        if (temp_graph.getPtr(node).?.count() < 3) {
                            try corner_set.put(allocator, node, {});
                        } else {
                            _ = corner_set.swapRemove(node);
                        }
                        if (temp_graph.getPtr(child).?.count() < 3) {
                            try corner_set.put(allocator, child, {});
                        } else {
                            _ = corner_set.swapRemove(child);
                        }
                    } else unreachable;

                    if (char == '\n') {
                        curr_node = null;
                    }
                },
                else => unreachable,
            }
        }

        var graph = ListGraph([]const u8).init(allocator);
        try graph.ensureTotalCapacity(temp_graph.count());
        var it = temp_graph.iterator();
        while (it.next()) |entry| {
            var list = try allocator.alloc([]const u8, entry.value_ptr.count());
            for (entry.value_ptr.keys(), 0..) |node, i| {
                list[i] = node;
            }
            graph.putAssumeCapacity(entry.key_ptr.*, list);
        }

        return Grid{ .graph = graph, .corner_set = corner_set, .allocator = allocator };
    }

    pub fn deinit(self: *Grid) void {
        var it = self.graph.valueIterator();
        while (it.next()) |list| {
            self.allocator.free(list.*);
        }
        self.corner_set.deinit(self.allocator);
        self.graph.deinit();
        self.* = undefined;
    }

    fn isBorderNode(self: *ListGraphIterator([]const u8, void), context: void, node: []const u8) bool {
        _ = context;
        return self.graph.get(node).?.len < 4;
    }

    pub fn borderIterator(self: *Grid, node: []const u8) !ListGraphIterator([]const u8, void) {
        if (!self.graph.contains(node)) return Error.InvalidNode;
        if (self.graph.get(node).?.len > 3) return Error.NotBorderNode;

        var data_type = ListGraphDataType([]const u8).init(.depth_first);
        try data_type.push(self.allocator, node);

        return .{ .allocator = self.allocator, .graph = &self.graph, .data_type = data_type, .isValid = &isBorderNode, .context = {} };
    }

    fn isOrthogonalNode(self: *ListGraphIterator([]const u8, []const u8), context: []const u8, node: []const u8) bool {
        const prev_node = context;
        if (std.mem.eql(u8, node, prev_node)) return true;
        return for (self.graph.get(node).?) |child_node| {
            if (std.mem.eql(u8, child_node, prev_node)) continue;
            if (self.visited.contains(child_node)) break false;
        } else true;
    }

    pub fn orthogonalIterator(self: *Grid, node: []const u8) !ListGraphIterator([]const u8, []const u8) {
        if (!self.graph.contains(node)) return Error.InvalidNode;
        if (self.graph.get(node).?.len != 3) return Error.NotEdgeNode;

        var data_type = ListGraphDataType([]const u8).init(.breadth_first);
        try data_type.push(self.allocator, node);

        var visited = LeanSet([]const u8).empty;
        for (self.graph.get(node).?) |child_node| {
            if (self.graph.get(child_node).?.len > 3) continue;
            try visited.put(self.allocator, child_node, {});
        }

        return .{ .allocator = self.allocator, .graph = &self.graph, .data_type = data_type, .isValid = &isOrthogonalNode, .context = node, .visited = visited };
    }

    pub fn findMiddleNodeBetweenAnyAdjacentCorners(self: *Grid) ![]const u8 {
        const corner = self.corner_set.keys()[0];
        var fast_it = try self.borderIterator(corner);
        defer fast_it.deinit();
        var slow_it = try self.borderIterator(corner);
        defer slow_it.deinit();

        var i: usize = 0;
        while (try fast_it.next()) |curr_node| : (i += 1) {
            if (i > 0 and self.graph.get(curr_node).?.len == 2) {
                const _middle_node = try slow_it.next();
                return _middle_node.?;
            }
            if (i % 2 == 0) _ = try slow_it.next();
        }
        unreachable;
    }

    pub fn findMiddleNodeBetweenOppositeEdgesFrom(self: *Grid, node: []const u8) ![]const u8 {
        var fast_it = try self.orthogonalIterator(node);
        defer fast_it.deinit();
        var slow_it = try self.orthogonalIterator(node);
        defer slow_it.deinit();

        var i: usize = 0;
        while (try fast_it.next()) |curr_node| : (i += 1) {
            fast_it.context = curr_node;

            if (i > 0 and self.graph.get(curr_node).?.len == 3) {
                const _center_node = try slow_it.next();
                return _center_node.?;
            }
            if (i % 2 == 0) {
                slow_it.context = (try slow_it.next()).?;
            }
        }
        unreachable;
    }
};

fn debugPrintGraph(graph: *const ListGraph([]const u8)) void {
    var it = graph.iterator();
    while (it.next()) |entry| {
        std.debug.print("{f} ({d}) ->", .{
            std.zig.fmtString(entry.key_ptr.*),
            entry.value_ptr.*.len,
        });
        for (entry.value_ptr.*) |child| {
            std.debug.print(" {f}", .{std.zig.fmtString(child)});
        }
        std.debug.print("\n", .{});
    }
}

fn debugPrintGrid(grid: *const Grid) void {
    debugPrintGraph(&grid.graph);
    std.debug.print("corners ({d}):", .{grid.corner_set.count()});
    for (grid.corner_set.keys()) |c| {
        std.debug.print(" {f}", .{std.zig.fmtString(c)});
    }
    std.debug.print("\n", .{});
}

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/06.txt");

    // const input =
    //     \\7-8
    //     \\6-9,8
    //     \\1-4,6
    //     \\5-7,6,2
    //     \\9-2,4
    //     \\3-1
    //     \\8-3
    //     \\
    // ;

    var grid = try Grid.init(allocator, input);
    defer grid.deinit();

    const middle_node = try grid.findMiddleNodeBetweenAnyAdjacentCorners();
    const center_node = try grid.findMiddleNodeBetweenOppositeEdgesFrom(middle_node);

    return std.fmt.allocPrint(allocator, "{s}", .{center_node});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    const data = @embedFile("../data/06.txt");
    const input = std.mem.trimEnd(u8, data, "\n");
    _ = input;

    return std.fmt.allocPrint(allocator, "{d}", .{0});
}
