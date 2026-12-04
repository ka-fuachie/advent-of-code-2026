const std = @import("std");

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const data = @embedFile("../data/04.txt");
    const input = std.mem.trimEnd(u8, data, "\n");

    // const input =
    //     \\rgbrgbrgbr
    //     \\?rv
    //     \\o??v???y
    //     \\??bg?v??
    //     \\??b?????
    //     \\???
    // ;
    // const input =
    //     \\grgg
    //     \\rgrr
    //     \\grgg?
    //     \\rgrrg
    //     \\g?g?r
    //     \\gr?gg
    //     \\ggrggg
    //     \\rggrrg
    //     \\gr??gg
    //     \\rgrrbrr
    //     \\rrggrrgr
    //     \\rgrrgrrgrr
    // ;

    var lines = std.mem.splitScalar(u8, input, '\n');
    var total: usize = 0;

    while (lines.next()) |line| {
        var buffer = try allocator.alloc(u8, line.len);
        defer allocator.free(buffer);

        var p: []u8 = buffer[0..1];
        @memcpy(p, line[0..1]);

        var i: usize = 0;
        while (i < line.len) : (i += 1) {
            if (i == 0) continue;
            const char = line[i];
            const p_curr = i % p.len;

            if (p[p_curr] == '?' or char == '?') {
                if (p[p_curr] == '?') p[p_curr] = char;
                continue;
            }
            if (p[p_curr] == char) continue;

            const next_p_end = p.len + 1;
            p = buffer[0..next_p_end];
            @memcpy(p, line[0..next_p_end]);
            i = next_p_end - 1;
        }

        total += p.len;
    }

    return std.fmt.allocPrint(allocator, "{d}", .{total});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    const data = @embedFile("../data/04.txt");
    const input = std.mem.trimEnd(u8, data, "\n");

    // const input =
    //     \\rro??
    //     \\?g
    //     \\?g???
    //     \\??r?????
    //     \\??g?
    //     \\??
    //     \\yy?v?o
    //     \\???v
    //     \\b?g??
    //     \\?y??v?or
    //     \\????r?o
    //     \\??
    //     \\?????
    //     \\?r??v?r
    // ;

    var lines = std.mem.splitScalar(u8, input, '\n');
    var code = std.ArrayList(u8).empty;
    defer code.deinit(allocator);

    while (lines.next()) |line| {
        try code.appendSlice(allocator, line);
    }

    var buffer = try allocator.alloc(u8, code.items.len);
    defer allocator.free(buffer);

    var p: []u8 = buffer[0..1];
    @memcpy(p, code.items[0..1]);

    var i: usize = 0;
    while (i < code.items.len) : (i += 1) {
        if (i == 0) continue;
        const char = code.items[i];
        const p_curr = i % p.len;

        if (p[p_curr] == '?' or char == '?') {
            if (p[p_curr] == '?') p[p_curr] = char;
            continue;
        }
        if (p[p_curr] == char) continue;

        const next_p_end = p.len + 1;
        p = buffer[0..next_p_end];
        @memcpy(p, code.items[0..next_p_end]);
        i = next_p_end - 1;
    }

    return std.fmt.allocPrint(allocator, "{d}", .{p.len});
}
