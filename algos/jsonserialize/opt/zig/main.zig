// jsonserialize, optimized table (see algos/OPT.md): the single-thread algorithm
// (single/README.md), with the ten builds and writes (independent rounds) run by BENCH_CPU
// std.Threads taking rounds from an atomic counter, each building in a std.heap.ArenaAllocator of its
// own, emptied after each round but keeping its memory (reset .retain_capacity, regions of the
// optimized table); the text of the last round is checked; Zig
// version: std.json.Value trees of the standard library (objects are ArrayHashMaps that keep the
// members in insertion order, like every other version). 10 times, builds the document of n records
// (single/README.md) and writes it in compact form with std.json.Stringify; prints the size and the
// CRC-32 (IEEE) of the last text.
const std = @import("std");
const json = std.json;
const Value = json.Value;

const Gen = struct {
    state: u64,

    fn next(g: *Gen) u64 {
        g.state = g.state *% 6364136223846793005 +% 1442695040888963407;
        return g.state >> 33;
    }

    fn record(g: *Gen, a: std.mem.Allocator, i: u64) !Value {
        var r: json.ObjectMap = .empty;
        try r.put(a, "active", .{ .bool = g.next() % 2 == 0 });
        try r.put(a, "big", .{ .integer = @as(i64, @intCast(g.next() % 1000000007)) * 1000 });
        try r.put(a, "id", .{ .integer = @intCast(i) });
        try r.put(a, "name", .{ .string = try std.fmt.allocPrint(a, "user-{d}", .{g.next() % 1000000}) });
        var depth: json.ObjectMap = .empty;
        try depth.put(a, "value", .{ .integer = @intCast(i % 1000) });
        var nested: json.ObjectMap = .empty;
        try nested.put(a, "depth", .{ .object = depth });
        try r.put(a, "nested", .{ .object = nested });
        const note = if (i % 16 == 0) "line\n\"quoted\"\\end" else try std.fmt.allocPrint(a, "note {d}", .{i});
        try r.put(a, "note", .{ .string = note });
        var scores = try json.Array.initCapacity(a, 4);
        for (0..4) |_| {
            scores.appendAssumeCapacity(.{ .float = @as(f64, @floatFromInt(2 * (g.next() % 200000) + 1)) / 4.0 });
        }
        try r.put(a, "scores", .{ .array = scores });
        const count = g.next() % 4;
        var tags = try json.Array.initCapacity(a, count);
        for (0..count) |_| {
            tags.appendAssumeCapacity(.{ .string = try std.fmt.allocPrint(a, "t{d}", .{g.next() % 50}) });
        }
        try r.put(a, "tags", .{ .array = tags });
        return .{ .object = r };
    }
};

fn build(a: std.mem.Allocator, n: u64) !Value {
    var g: Gen = .{ .state = 42 };
    var records = try json.Array.initCapacity(a, n);
    for (0..n) |i| records.appendAssumeCapacity(try g.record(a, i));
    var root: json.ObjectMap = .empty;
    try root.put(a, "count", .{ .integer = @intCast(n) });
    try root.put(a, "records", .{ .array = records });
    return .{ .object = root };
}

/// The ten rounds and the text of the last one.
const Rounds = struct {
    gpa: std.mem.Allocator,
    n: u64,
    next: std.atomic.Value(usize) = .init(0),
    last: []u8 = &.{},
};

/// Takes rounds until none is left: builds the document in the arena of the thread, writes it, then
/// empties the arena while keeping its memory for the next round.
fn worker(r: *Rounds) void {
    var arena: std.heap.ArenaAllocator = .init(r.gpa);
    defer arena.deinit();
    while (true) {
        const round = r.next.fetchAdd(1, .monotonic);
        if (round >= 10) return;
        defer _ = arena.reset(.retain_capacity);
        const document = build(arena.allocator(), r.n) catch @panic("out of memory");
        const text = json.Stringify.valueAlloc(r.gpa, document, .{}) catch @panic("out of memory");
        if (round == 9) r.last = text else r.gpa.free(text);
    }
}

/// BENCH_CPU (benchmark harness) when it holds a positive number, else the processors available.
fn benchCpu() !usize {
    if (std.c.getenv("BENCH_CPU")) |p| {
        const n = std.fmt.parseInt(usize, std.mem.span(p), 10) catch 0;
        if (n > 0) return n;
    }
    return std.Thread.getCpuCount();
}

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: u64 = if (args.len > 1) try std.fmt.parseInt(u64, args[1], 10) else 1000;
    const gpa = init.gpa;

    var rounds: Rounds = .{ .gpa = gpa, .n = n };
    const running = try gpa.alloc(std.Thread, try benchCpu());
    defer gpa.free(running);
    for (running) |*t| t.* = try std.Thread.spawn(.{}, worker, .{&rounds});
    for (running) |t| t.join();
    const text = rounds.last;

    var buf: [64]u8 = undefined;
    const out = try std.fmt.bufPrint(&buf, "bytes={d} crc32={d}\n", .{ text.len, std.hash.Crc32.hash(text) });
    _ = std.c.write(1, out.ptr, out.len);
}
