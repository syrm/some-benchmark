// Adapted from hanabi1224/Programming-Language-Benchmarks, bench/algorithm/fannkuch-redux/2-m.zig
// (https://github.com/hanabi1224/Programming-Language-Benchmarks), MIT License:
// Copyright (c) 2021 hanabi1224. Permission is hereby granted, free of charge, to any person
// obtaining a copy of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights to use, copy,
// modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
// permit persons to whom the Software is furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in all copies or
// substantial portions of the Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
// KIND, EXPRESS OR IMPLIED.
//
// Adaptations for the Tenor comparison (each marked "Adaptation" below when not mechanical):
// ported to the I/O and argument API of Zig 0.17 (std.io and std.process.args were replaced by
// std.Io; see the compatibility block at the end), managed ArrayList.

const std = @import("std");

// Adaptation (bug fix): vectors of 16 lanes; with 12 (the original) a flip of the 12 elements of
// n = 12, the Benchmarks Game size, selects no mask in applyMask and reaches unreachable.
const max_n = 16;
/// Largest n whose n! fits the u32 of factorial.
const max_perm_n = 12;
const Vec = @Vector(max_n, u8);

fn runInParallel(tasks: []std.Thread, len: usize, comptime f: anytype, args: anytype) !void {
    const len_per_task = @divTrunc(len, tasks.len + 1);
    for (tasks, 0..) |*task, i| {
        const first = len_per_task * i;
        const last = first + len_per_task;
        task.* = try std.Thread.spawn(.{}, f, .{ first, last } ++ args);
    }
    @call(.auto, f, .{ tasks.len * len_per_task, len } ++ args);
    for (tasks) |*task| task.join();
}

fn reverse_mask(n: u8) Vec {
    // global constant is not used to workaround a compiler bug
    var v = Vec{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 };
    var i: u8 = 0;
    while (i < n) : (i += 1) v[i] = n - i - 1;
    return v;
}

fn rotate_mask(n: u8) Vec {
    var v = Vec{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 };
    var i: u8 = 0;
    while (i < n) : (i += 1) v[i] = (i + 1) % n;
    return v;
}

fn nextPermMask(n: u8) Vec {
    @setEvalBranchQuota(100000);
    var v = Vec{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 };
    var i: u8 = 2;
    while (i <= n) : (i += 1) v = applyMask(v, i, rotate_mask);
    return v;
}

fn applyMask(a: Vec, n: u8, comptime mask: anytype) Vec {
    comptime var i: u8 = 0;
    inline while (i < max_n) : (i += 1) if (i == n) return @shuffle(u8, a, undefined, mask(i));
    unreachable;
}

fn pfannkuchen(perm: Vec) u32 {
    var flip_count: u32 = 0;
    var a = perm;
    while (true) {
        const k = a[0];
        if (k == 0) return flip_count;
        a = applyMask(a, k + 1, reverse_mask);
        flip_count += 1;
    }
}

fn factorial(n: u8) u32 {
    var res: u32 = 1;
    var i: u8 = 2;
    while (i <= n) : (i += 1) res *= i;
    return res;
}

fn factorialComptime(n: u8) u32 {
    comptime var i = 0;
    // Adaptation (bug fix): up to n = 12 included; the original stops before max_n = 12 and
    // reaches unreachable (undefined behavior in ReleaseFast) for n = 12.
    inline while (i <= max_perm_n) : (i += 1) if (i == n) return comptime factorial(i);
    unreachable;
}

fn countAtPos(n: u8, start: usize) [max_n]u8 {
    var count: [max_n]u8 = undefined;
    var r = start;
    var i = n;
    while (i > 0) {
        i -= 1;
        const total_perms = factorialComptime(i);
        count[i] = i + 1 - @as(u8, @intCast(r / total_perms));
        r %= total_perms;
    }
    return count;
}

fn permWithCount(n: u8, count: [max_n]u8) Vec {
    var perm = Vec{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 };
    const permVals = std.mem.asBytes(&perm);
    var i = n;
    while (i > 0) : (i -= 1) std.mem.rotate(u8, permVals[0..i], i - count[i - 1]);
    return perm;
}

const Stats = struct {
    checksum: i32 = 0,
    max_flips: u32 = 0,
};

fn nextPermutation(perm: Vec, count: []u8) ?Vec {
    const r = for (count, 0..) |v, i| {
        if (v != 1) break @as(u8, @intCast(i));
    } else return null;
    const next_perm = applyMask(perm, r + 1, nextPermMask);
    count[r] -= 1;
    for (count[0..r], 0..) |*v, i| v.* = @intCast(i + 1);
    return next_perm;
}

fn pfannkuchenStats(first: usize, last: usize, n: u8, res: *Stats) void {
    var count = countAtPos(n, first);
    var perm = permWithCount(n, count);
    var stats = Stats{};
    var i = first;
    while (i < last) : (i += 1) {
        const flips = pfannkuchen(perm);
        const parity = 1 - @as(i32, @intCast(i % 2)) * 2;
        stats.max_flips = @max(stats.max_flips, flips);
        stats.checksum += @as(i32, @intCast(flips)) * parity;
        perm = nextPermutation(perm, count[0..n]) orelse break;
    }
    _ = @atomicRmw(u32, &res.max_flips, .Max, stats.max_flips, .seq_cst);
    _ = @atomicRmw(i32, &res.checksum, .Add, stats.checksum, .seq_cst);
}

fn originalMain() !void {
    const n = try get_n();

    var tasks_buf: [64]std.Thread = undefined;
    const task_count = @min(try benchCpu(), tasks_buf.len + 1);
    const tasks = tasks_buf[0 .. task_count - 1];
    var stats = Stats{};
    const perms_count = factorialComptime(n);
    try runInParallel(tasks, perms_count, pfannkuchenStats, .{ n, &stats });

    const stdout = compatStdout();
    try stdout.print("{d}\nPfannkuchen({d}) = {d}\n", .{ stats.checksum, n, stats.max_flips });
}

fn get_n() !u8 {
    var arg_it = compatArgs();
    _ = arg_it.skip();
    const arg = arg_it.next() orelse return 10;
    return try std.fmt.parseInt(u8, arg, 10);
}

// ---- Adaptation: Zig 0.17 compatibility (std.Io replaces std.io and std.process.args) ----
var compat_io: std.Io = undefined;
var compat_args: []const [:0]const u8 = &.{};
var compat_stdout_buffer: [1 << 16]u8 = undefined;
var compat_stdout_writer: std.Io.File.Writer = undefined;

const CompatArgs = struct {
    i: usize = 0,
    fn skip(self: *CompatArgs) bool {
        if (self.i >= compat_args.len) return false;
        self.i += 1;
        return true;
    }
    fn next(self: *CompatArgs) ?[:0]const u8 {
        if (self.i >= compat_args.len) return null;
        self.i += 1;
        return compat_args[self.i - 1];
    }
};

fn compatArgs() CompatArgs {
    return .{};
}

fn compatStdout() *std.Io.Writer {
    return &compat_stdout_writer.interface;
}

/// BENCH_CPU (benchmark harness) when it holds a positive number, else the processors available.
fn benchCpu() !usize {
    if (std.c.getenv("BENCH_CPU")) |p| {
        const v = std.mem.span(p);
        const n = std.fmt.parseInt(usize, v, 10) catch 0;
        if (n > 0) return n;
    }
    return std.Thread.getCpuCount();
}

pub fn main(init: std.process.Init) !void {
    compat_io = init.io;
    compat_args = try init.minimal.args.toSlice(init.arena.allocator());
    compat_stdout_writer = std.Io.File.stdout().writerStreaming(init.io, &compat_stdout_buffer);
    try originalMain();
    try compat_stdout_writer.interface.flush();
}
