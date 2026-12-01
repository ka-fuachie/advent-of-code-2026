const std = @import("std");

fn compareIdsByMostCommon(map: std.StringHashMap(u32), a: []const u8, b: []const u8) bool {
    return map.get(a).? > map.get(b).?;
}

fn compareIdsByLeastCommon(map: std.StringHashMap(u32), a: []const u8, b: []const u8) bool {
    return map.get(a).? < map.get(b).?;
}

pub fn part01(allocator: std.mem.Allocator) ![]const u8 {
    var map = std.StringHashMap(u32).init(allocator);
    defer map.deinit();

    // const input = "57\n57\n55\n57\n76\n78\n57\n45\n43\n78\n43\n76\n43\n78\n57\n45\n57\n76\n43\n43\n76";
    const data = @embedFile("../data/01.txt");
    const input = std.mem.trimEnd(u8, data, "\n");
    var lines = std.mem.splitScalar(u8, input, '\n');

    while (lines.next()) |line| {
        const entry = try map.getOrPut(line);
        if (!entry.found_existing) {
            entry.value_ptr.* = 0;
        }
        entry.value_ptr.* += 1;
    }

    var ids = try allocator.alloc([]const u8, map.count());
    defer allocator.free(ids);

    var it = map.keyIterator();
    var i: usize = 0;
    while (it.next()) |key_ptr| : (i += 1) {
        ids[i] = key_ptr.*;
    }

    std.mem.sort([]const u8, ids, map, compareIdsByMostCommon);

    const a = try std.fmt.parseInt(u32, ids[0], 10);
    const b = try std.fmt.parseInt(u32, ids[1], 10);
    const c = try std.fmt.parseInt(u32, ids[2], 10);
    return std.fmt.allocPrint(allocator, "{d}", .{a * b * c});
}

pub fn part02(allocator: std.mem.Allocator) ![]const u8 {
    var map = std.StringHashMap(u32).init(allocator);
    defer map.deinit();

    // const input = "57\n57\n55\n57\n76\n78\n57\n45\n43\n78\n43\n76\n43\n78\n57\n45\n57\n76\n43\n43\n76";
    const data = @embedFile("../data/01.txt");
    const input = std.mem.trimEnd(u8, data, "\n");
    var lines = std.mem.splitScalar(u8, input, '\n');

    while (lines.next()) |line| {
        const entry = try map.getOrPut(line);
        if (!entry.found_existing) {
            entry.value_ptr.* = 0;
        }
        entry.value_ptr.* += 1;
    }

    var ids = try allocator.alloc([]const u8, map.count());
    defer allocator.free(ids);

    var it = map.keyIterator();
    var i: usize = 0;
    while (it.next()) |key_ptr| : (i += 1) {
        ids[i] = key_ptr.*;
    }

    std.mem.sort([]const u8, ids, map, compareIdsByLeastCommon);

    const a = try std.fmt.parseInt(u32, ids[0], 10);
    const b = try std.fmt.parseInt(u32, ids[1], 10);
    const c = try std.fmt.parseInt(u32, ids[2], 10);
    return std.fmt.allocPrint(allocator, "{d}", .{a * b * c});
}
