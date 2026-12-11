const std = @import("std");

const Instruction = enum {
    add,
    sub,
};

const Condition = enum {
    gt,
    lt,
};

fn parseArg(comptime T: type, program: []const u8, start: usize, end: usize) T {
    return std.fmt.parseInt(T, program[start..end], 10) catch unreachable;
}

fn runProgram(program: []const u8, init: i64) i64 {
    var acc: i64 = init;
    var curr_instruction: ?Instruction = null;
    var curr_instruction_arg: ?i64 = null;
    var curr_condition: ?Condition = null;
    var buf_start: ?usize = null;

    var i: usize = 6; // skip starting "acc = "
    while (i < program.len) {
        switch (program[i]) {
            'a' => {
                curr_instruction = .add;
                i += 6; // skip to start of added number
            },
            '0'...'9', '-' => {
                if (buf_start == null) buf_start = i;
                i += 1;
            },
            ' ' => {
                if (curr_instruction == null) {
                    // after arg in sub instruction
                    const arg = if (buf_start) |start| parseArg(i64, program, start, i) else unreachable;
                    curr_instruction = .sub;
                    curr_instruction_arg = arg;
                    i += 6; // skip to after "acc"
                    buf_start = null;
                } else if (curr_instruction_arg == null) {
                    // after arg in add instruction before if
                    const arg = if (buf_start) |start| parseArg(i64, program, start, i) else unreachable;
                    curr_instruction_arg = arg;
                    i += 8; // skip to condition operator
                    buf_start = null;
                } else {
                    // after "acc" in sub instruction before if
                    i += 8; // skip to condition operator
                }
            },
            '>' => {
                curr_condition = .gt;
                i += 2; // skip to start of condition arg
            },
            '<' => {
                curr_condition = .lt;
                i += 2; // skip to start of condition arg
            },
            '\n' => {
                const can_execute = if (curr_condition) |condition| blk: {
                    const arg = if (buf_start) |start| parseArg(i64, program, start, i) else unreachable;
                    break :blk switch (condition) {
                        .gt => acc > arg,
                        .lt => acc < arg,
                    };
                } else true;

                if (can_execute) {
                    if (curr_instruction) |instruction| {
                        switch (instruction) {
                            .add => {
                                const arg = if (curr_instruction_arg) |a| a else blk: {
                                    break :blk if (buf_start) |start| parseArg(i64, program, start, i) else unreachable;
                                };
                                acc += arg;
                            },
                            .sub => {
                                if (curr_instruction_arg) |arg| {
                                    acc = arg - acc;
                                } else unreachable;
                            },
                        }
                    } else unreachable;
                }

                i += 7; // skip next instruction's "acc = "
                curr_instruction = null;
                curr_instruction_arg = null;
                curr_condition = null;
                buf_start = null;
            },
            else => unreachable,
        }
    }
    return acc;
}

pub fn part1(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/11.txt");
    // const input =
    //     \\acc = acc + 48 if acc < 460
    //     \\acc = 1538 - acc
    //     \\acc = 2109 - acc if acc > 1055
    //     \\acc = acc + 513
    //     \\acc = acc + -8 if acc > 1554
    //     \\acc = 3937 - acc
    //     \\acc = 4773 - acc if acc > 2385
    //     \\acc = acc + 1 if acc > 2380
    //     \\acc = 4765 - acc if acc < 2382
    //     \\acc = acc + -1 if acc < 2384
    //     \\acc = 4769 - acc if acc < 2385
    //     \\acc = acc + -359
    //     \\
    // ;

    const id = runProgram(input, 2026);

    return std.fmt.allocPrint(allocator, "{d}", .{id});
}

pub fn part2(allocator: std.mem.Allocator) ![]const u8 {
    const input = @embedFile("../data/11.txt");

    _ = input;

    return std.fmt.allocPrint(allocator, "{d}", .{0});
}
