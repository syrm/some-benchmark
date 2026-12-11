// Adapted from hanabi1224/Programming-Language-Benchmarks, bench/algorithm/mandelbrot/1.zig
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
// std.Io; see the compatibility block at the end), managed ArrayList. Multithreaded version of
// zig-1 (the original has none): BENCH_CPU threads take the rows from an atomic counter, as the
// C #9 (OpenMP, dynamic schedule) and Tenor programs; mbrot8 is unchanged.

const std = @import("std");
const ArrayList = std.array_list.Managed;
const md5 = std.crypto.hash.Md5;

const VEC_SIZE = 8;
const Vec = @Vector(VEC_SIZE, f64);

const global_allocator = std.heap.c_allocator;

fn originalMain() !void {
    const n = try get_n();
    const size = (n + VEC_SIZE - 1) / VEC_SIZE * VEC_SIZE;
    const chunk_size = size / VEC_SIZE;
    const inv = 2.0 / @as(f64, @floatFromInt(size));
    var xloc = ArrayList(Vec).init(global_allocator);
    try xloc.ensureTotalCapacityPrecise(chunk_size);
    var i: usize = 0;
    while (i < chunk_size) : (i += 1) {
        const offset = i * VEC_SIZE;
        const v = Vec{
            init_xloc(offset, inv),
            init_xloc(offset + 1, inv),
            init_xloc(offset + 2, inv),
            init_xloc(offset + 3, inv),
            init_xloc(offset + 4, inv),
            init_xloc(offset + 5, inv),
            init_xloc(offset + 6, inv),
            init_xloc(offset + 7, inv),
        };
        try xloc.append(v);
    }

    const stdout = compatStdout();
    try stdout.print("P4\n{d} {d}\n", .{ size, size });

    // Adaptation: the rows are computed by BENCH_CPU threads (see Rows).
    const pixels = try global_allocator.alloc(u8, size * chunk_size);
    var rows: Rows = .{ .xloc = xloc.items, .pixels = pixels, .size = size, .inv = inv };
    const threads = try global_allocator.alloc(std.Thread, @min(try benchCpu(), size) - 1);
    for (threads) |*t| t.* = try std.Thread.spawn(.{}, Rows.run, .{&rows});
    rows.run();
    for (threads) |t| t.join();

    // Adaptation: the image itself is written, as in the Benchmarks Game (the original prints its MD5).
    try stdout.writeAll(pixels);
}

/// Adaptation: the rows of the image, taken by the threads from an atomic counter.
const Rows = struct {
    xloc: []const Vec,
    pixels: []u8,
    size: usize,
    inv: f64,
    next: std.atomic.Value(usize) = .init(0),

    fn run(self: *Rows) void {
        const chunk_size = self.xloc.len;
        while (true) {
            const y = self.next.fetchAdd(1, .monotonic);
            if (y >= self.size) return;
            const ci = @as(f64, @floatFromInt(y)) * self.inv - 1.0;
            const row = self.pixels[y * chunk_size ..][0..chunk_size];
            for (row, self.xloc) |*p, cr| p.* = mbrot8(cr, ci);
        }
    }
};

/// BENCH_CPU (benchmark harness) when it holds a positive number, else the processors available.
fn benchCpu() !usize {
    if (std.c.getenv("BENCH_CPU")) |p| {
        const v = std.mem.span(p);
        const n = std.fmt.parseInt(usize, v, 10) catch 0;
        if (n > 0) return n;
    }
    return std.Thread.getCpuCount();
}

fn mbrot8(cr: Vec, civ: f64) u8 {
    const ci = @as(Vec, @splat(civ));
    const zero: f64 = 0.0;
    var zr = @as(Vec, @splat(zero));
    var zi = @as(Vec, @splat(zero));
    var tr = @as(Vec, @splat(zero));
    var ti = @as(Vec, @splat(zero));
    var absz = @as(Vec, @splat(zero));

    var _i: u8 = 0;
    while (_i < 10) : (_i += 1) {
        var _j: u8 = 0;
        while (_j < 5) : (_j += 1) {
            zi = (zr + zr) * zi + ci;
            zr = tr - ti + cr;
            tr = zr * zr;
            ti = zi * zi;
        }
        absz = tr + ti;
        // Zig 0.17: a vector is indexed at run time through an array.
        const absz_lanes: [VEC_SIZE]f64 = absz;
        var terminate = true;
        var i: u8 = 0;
        while (i < VEC_SIZE) : (i += 1) {
            if (absz_lanes[i] <= 4.0) {
                terminate = false;
                break;
            }
        }
        if (terminate) {
            return 0;
        }
    }
    var accu: u8 = 0;
    const absz_final: [VEC_SIZE]f64 = absz;
    var i: u8 = 0;
    while (i < VEC_SIZE) : (i += 1) {
        if (absz_final[i] <= 4.0) {
            const lhs: u8 = 0x80;
            accu |= (lhs >> @as(u3, @intCast(i)));
        }
    }
    return accu;
}

fn init_xloc(i: usize, inv: f64) f64 {
    return @as(f64, @floatFromInt(i)) * inv - 1.5;
}

fn get_n() !usize {
    var arg_it = compatArgs();
    _ = arg_it.skip();
    const arg = arg_it.next() orelse return 200;
    return try std.fmt.parseInt(usize, arg, 10);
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

pub fn main(init: std.process.Init) !void {
    compat_io = init.io;
    compat_args = try init.minimal.args.toSlice(init.arena.allocator());
    compat_stdout_writer = std.Io.File.stdout().writerStreaming(init.io, &compat_stdout_buffer);
    try originalMain();
    try compat_stdout_writer.interface.flush();
}
