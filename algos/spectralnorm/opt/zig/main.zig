// spectral-norm, opt table (SPEC.md §5.4, annex A.13): the single's algorithm (A(i, j) divided for
// each element, one scalar sum per row in the order j = 0 … n-1) and its vectors u, v, tmp, with
// family 1 only: the multi's T = BENCH_CPU blocks of contiguous rows [n*t/T, n*(t+1)/T) of each of the
// 40 products run as the tasks of a std.Io.Group on the thread pool of std.Io.Threaded, whose threads
// are created once and kept, instead of one std.Thread spawned and joined per block. The pool has at
// most T-1 threads; when they are all busy, the main thread runs the next block itself, so at most T
// threads compute. The dot products and the output are computed on the main thread as in the single,
// so the result does not depend on T.

const std = @import("std");

fn a(i: usize, j: usize) f64 {
    const d: i64 = @intCast((i + j) * (i + j + 1) / 2 + i + 1); // signed: one cvtsi2sd on x86-64-v1, as C int; usize→f64 takes several
    return 1.0 / @as(f64, @floatFromInt(d));
}

// Rows from.. of A·v (Aᵗ·v if transposed), one per element of out.
fn rows(v: []const f64, out: []f64, from: usize, transposed: bool) void {
    for (out, from..) |*o, i| {
        var s: f64 = 0.0;
        for (v, 0..) |x, j| s += (if (transposed) a(j, i) else a(i, j)) * x;
        o.* = s;
    }
}

fn product(io: std.Io, nt: usize, v: []const f64, out: []f64, transposed: bool) !void {
    const n = v.len;
    var group: std.Io.Group = .init;
    for (0..nt) |t| {
        const from = n * t / nt;
        group.async(io, rows, .{ v, out[from .. n * (t + 1) / nt], from, transposed });
    }
    try group.await(io);
}

// T: BENCH_CPU when it holds a positive integer, else the number of logical processors.
fn threadCount(bench_cpu: ?[]const u8) !usize {
    const t = if (bench_cpu) |s| std.fmt.parseInt(usize, s, 10) catch 0 else 0;
    return if (t > 0) t else std.Thread.getCpuCount();
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = if (args.next()) |s| try std.fmt.parseInt(usize, s, 10) else 5500;
    const gpa = init.gpa;
    const nt = try threadCount(init.environ_map.get("BENCH_CPU"));
    var pool: std.Io.Threaded = .init(gpa, .{ .async_limit = .limited(nt - 1) });
    defer pool.deinit();
    const io = pool.io();
    const u = try gpa.alloc(f64, n);
    defer gpa.free(u);
    const v = try gpa.alloc(f64, n);
    defer gpa.free(v);
    const tmp = try gpa.alloc(f64, n);
    defer gpa.free(tmp);
    @memset(u, 1.0);
    @memset(v, 0.0);
    @memset(tmp, 0.0);
    for (0..10) |_| {
        try product(io, nt, u, tmp, false);
        try product(io, nt, tmp, v, true);
        try product(io, nt, v, tmp, false);
        try product(io, nt, tmp, u, true);
    }
    var vbv: f64 = 0.0;
    var vv: f64 = 0.0;
    for (u, v) |x, y| {
        vbv += x * y;
        vv += y * y;
    }
    // printf rounds from the exact binary value, ties to even (SPEC.md §4.7); std.fmt's {d:.9} rounds
    // the shortest round-trip digits half up, a double rounding.
    _ = std.c.printf("%.9f\n", @sqrt(vbv / vv));
}
