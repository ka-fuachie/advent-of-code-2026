const std = @import("std");

const Location = union(enum) {
    coords: [2]i32,
    offset: struct { amount: [2]i32, from: []const u8 },
    between: [2][]const u8,
};

const LocationRecord = union(enum) { value: Location, set: std.ArrayList(Location) };

const LocationRecordError = error{UnknownLocationRecordId};

fn parseLocations(allocator: std.mem.Allocator, input: []const u8) !std.StringHashMap(LocationRecord) {
    var locations = std.StringHashMap(LocationRecord).init(allocator);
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
                        const result = try locations.getOrPut(location_id);
                        if (!result.found_existing) {
                            result.value_ptr.* = .{ .set = .empty };
                        }
                        try result.value_ptr.set.append(allocator, location.*);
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
fn getDebugLocation(allocator: std.mem.Allocator, location: Location) ![]const u8 {
    return switch (location) {
        .coords => |c| std.fmt.allocPrint(allocator, "({d},{d})", .{ c[0], c[1] }),
        .offset => |o| std.fmt.allocPrint(allocator, "{s}+({d},{d})", .{ o.from, o.amount[0], o.amount[1] }),
        .between => |b| std.fmt.allocPrint(allocator, "{s}~{s}", .{ b[0], b[1] }),
    };
}

fn getDebugLocationRecord(allocator: std.mem.Allocator, record: LocationRecord) ![]const u8 {
    switch (record) {
        .value => |location| {
            return getDebugLocation(allocator, location);
        },
        .set => |set| {
            var list: std.ArrayList(u8) = .empty;
            defer list.deinit(allocator);

            try list.print(allocator, "{{{d}}}[", .{set.items.len});
            for (set.items, 0..) |location, i| {
                const d = try getDebugLocation(allocator, location);
                defer allocator.free(d);
                try list.appendSlice(allocator, d);
                if (i + 1 != set.items.len) try list.append(allocator, ',');
            }
            try list.append(allocator, ']');

            return std.fmt.allocPrint(allocator, "{s}", .{list.items});
        },
    }
}

fn ensureCoords(allocator: std.mem.Allocator, location_id: []const u8, locations: std.StringHashMap(LocationRecord)) !void {
    if (locations.get(location_id)) |location| {
        if (location == .value) return;
    } else return LocationRecordError.UnknownLocationRecordId;

    var stack = std.ArrayList([]const u8).empty;
    defer stack.deinit(allocator);

    try stack.append(allocator, location_id);
    while (stack.pop()) |id| {
        if (locations.get(id)) |record| {
            const locstr = try getDebugLocationRecord(allocator, record);
            std.debug.print("[{d}] - {s}:{s}\n", .{ stack.items.len, id, locstr });
            defer allocator.free(locstr);
        } else {
            std.debug.print("[{d}] - {s}:NOT_FOUND\n", .{ stack.items.len, id });
        }

        if (locations.getPtr(id)) |location| {
            switch (location.*) {
                .value => unreachable,
                .set => |set| {
                    var val: ?*Location = null;
                    for (set.items) |*location_value| {
                        switch (location_value.*) {
                            .coords => val = location_value,
                            .offset => {},
                            .between => {},
                        }
                    }

                    if (val) |location_val| {
                        const resolved = location_val.*;
                        location.*.set.deinit(allocator);
                        location.* = .{ .value = resolved };
                        continue;
                    }

                    try stack.append(allocator, id);
                    for (set.items) |*location_value| {
                        switch (location_value.*) {
                            .coords => unreachable,
                            .offset => |*loc| {
                                const o_from = locations.get(loc.from);
                                if (o_from) |from| {
                                    if (from == .value and from.value == .coords) {
                                        location_value.* = .{ .coords = .{ from.value.coords[0] + loc.amount[0], from.value.coords[1] + loc.amount[1] } };
                                    } else {
                                        try stack.append(allocator, loc.from);
                                    }
                                }
                            },
                            .between => |*pair| {
                                const o_a = locations.get(pair.*[0]);
                                const o_b = locations.get(pair.*[1]);

                                if (o_a != null and o_b != null) {
                                    const a = o_a.?;
                                    const b = o_b.?;

                                    if (a == .value and a.value == .coords and b == .value and b.value == .coords) {
                                        location_value.* = .{ .coords = .{ @divTrunc(a.value.coords[0] + b.value.coords[0], 2), @divTrunc(a.value.coords[1] + b.value.coords[1], 2) } };
                                    } else {
                                        if (a != .value) try stack.append(allocator, pair.*[0]);
                                        if (b != .value) try stack.append(allocator, pair.*[1]);
                                    }
                                }
                            },
                        }
                    }
                },
            }
        }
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
    defer {
        var it = locations.valueIterator();
        while (it.next()) |location| {
            switch (location.*) {
                .value => continue,
                .set => |*set| set.deinit(allocator),
            }
        }
        locations.deinit();
    }

    try ensureCoords(allocator, "SHOVEL", locations);

    const shovel = locations.get("SHOVEL").?;
    return std.fmt.allocPrint(allocator, "{d},{d}", .{ shovel.value.coords[0], shovel.value.coords[1] });
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/07.txt");

    var locations = try parseLocations(allocator, input);
    defer {
        var it = locations.valueIterator();
        while (it.next()) |location| {
            switch (location.*) {
                .value => continue,
                .set => |*set| set.deinit(allocator),
            }
        }
        locations.deinit();
    }

    try ensureCoords(allocator, "X", locations);

    const x = locations.get("X").?;
    return std.fmt.allocPrint(allocator, "{d},{d}", .{ x.value.coords[0], x.value.coords[1] });
}
