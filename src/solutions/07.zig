const std = @import("std");

const Location = union(enum) {
    coords: [2]i32,
    offset: struct { amount: [2]i32, from: []const u8 },
    between: [2][]const u8,
};

fn parseLocations(allocator: std.mem.Allocator, input: []const u8) !std.StringHashMap(Location) {
    var locations = std.StringHashMap(Location).init(allocator);
    var i: usize = 0;
    var buf_start: ?usize = 0;

    var curr_location_id: ?[]const u8 = null;
    var curr_location: ?Location = null;

    while (i < input.len) {
        switch (input[i]) {
            'A'...'Z' => {
                if (buf_start == null) buf_start = i;
                i += 1;
            },
            '0'...'9' => {
                if (buf_start == null) buf_start = i;
                i += 1;
            },
            ' ' => {
                if (curr_location_id == null) {
                    // at end of location id at start of line
                    curr_location_id = input[buf_start.?..i];
                    // skip "is"
                    i += 4;
                } else if (curr_location) |*location| {
                    switch (location.*) {
                        .coords => unreachable,
                        .offset => |*loc| {
                            // at end of second offset
                            loc.amount[1] = try std.fmt.parseInt(i32, input[buf_start.?..i], 10);
                            // skip "from"
                            i += 6;
                        },
                        .between => |*pair| {
                            // after first location in pair
                            pair.*[0] = input[buf_start.?..i];
                            // skip "and"
                            i += 5;
                        },
                    }
                }

                buf_start = null;
            },
            ',' => {
                const num = try std.fmt.parseInt(i32, input[buf_start.?..i], 10);
                if (curr_location) |*location| {
                    switch (location.*) {
                        .coords => |*coords| coords.*[0] = num,
                        .offset => |*loc| loc.amount[0] = num,
                        .between => unreachable,
                    }
                } else unreachable;

                buf_start = null;
                i += 1;
            },
            '\n' => {
                if (curr_location) |*location| {
                    switch (location.*) {
                        .coords => |*coords| {
                            coords.*[1] = try std.fmt.parseInt(i32, input[buf_start.?..i], 10);
                        },
                        .offset => |*loc| {
                            loc.from = input[buf_start.?..i];
                        },
                        .between => |*pair| {
                            pair.*[1] = input[buf_start.?..i];
                        },
                    }

                    if (curr_location_id) |location_id| {
                        try locations.put(location_id, location.*);
                    } else unreachable;

                    buf_start = null;
                    i += 1;
                    curr_location = null;
                    curr_location_id = null;
                } else unreachable;
            },
            '+', '-' => {
                if (buf_start != null) unreachable;
                buf_start = i;

                if (curr_location == null) {
                    curr_location = .{ .offset = .{ .amount = std.mem.zeroes([2]i32), .from = "" } };
                }

                i += 1;
            },
            'a' => {
                if (input[i + 1] != 't') unreachable;
                // found "at"
                curr_location = .{ .coords = std.mem.zeroes([2]i32) };
                i += 3;
            },
            'b' => {
                curr_location = .{ .between = std.mem.zeroes([2][]const u8) };
                // skip "between"
                i += 8;
            },
            else => unreachable,
        }
    }

    return locations;
}

fn ensureCoords(allocator: std.mem.Allocator, location_id: []const u8, locations: std.StringHashMap(Location)) !void {
    var stack = std.ArrayList([]const u8).empty;
    defer stack.deinit(allocator);

    try stack.append(allocator, location_id);
    while (stack.pop()) |id| {
        if (locations.getPtr(id)) |location| {
            switch (location.*) {
                .coords => unreachable,
                .offset => |*loc| {
                    const from = locations.get(loc.from).?;
                    if (from == .coords) {
                        location.* = .{ .coords = .{ from.coords[0] + loc.amount[0], from.coords[1] + loc.amount[1] } };
                    } else {
                        try stack.append(allocator, id);
                        try stack.append(allocator, loc.from);
                    }
                },
                .between => |*pair| {
                    const a = locations.get(pair.*[0]).?;
                    const b = locations.get(pair.*[1]).?;

                    if (a == .coords and b == .coords) {
                        location.* = .{ .coords = .{ @divTrunc(a.coords[0] + b.coords[0], 2), @divTrunc(a.coords[1] + b.coords[1], 2) } };
                    } else {
                        try stack.append(allocator, id);
                        if (a != .coords) try stack.append(allocator, pair.*[0]);
                        if (b != .coords) try stack.append(allocator, pair.*[1]);
                    }
                },
            }
        } else unreachable;
    }
}

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/07.txt");

    // const input =
    //     \\A is at 10606,13707
    //     \\B is +17,-161 from A
    //     \\C is -91,+60 from D
    //     \\E is at 10379,13888
    //     \\G is +0,-0 from H
    //     \\SHOVEL is between F and C
    //     \\F is at 9960,13817
    //     \\D is between E and B
    //     \\
    // ;

    var locations = try parseLocations(allocator, input);
    defer locations.deinit();

    try ensureCoords(allocator, "SHOVEL", locations);

    const shovel = locations.get("SHOVEL").?;
    return std.fmt.allocPrint(allocator, "{d},{d}", .{ shovel.coords[0], shovel.coords[1] });
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    // const data = @embedFile("../data/07.txt");
    // const input = std.mem.trimEnd(u8, data, "\n");

    return std.fmt.allocPrint(allocator, "", .{});
}
