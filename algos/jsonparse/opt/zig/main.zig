// jsonparse, optimized table (see algos/OPT.md): the single-thread algorithm (single/README.md),
// with the ten parses and walks (independent rounds) run by BENCH_CPU std.Threads taking rounds
// from an atomic counter, each parsing into a std.heap.ArenaAllocator of its own, emptied after each
// round but keeping its memory (reset .retain_capacity, regions of the optimized table); the totals
// of the last round are printed; Zig version: std.json.Value
// trees of the standard library (objects are ArrayHashMaps that keep the members in insertion
// order, like every other version). Builds the document of n records (single/README.md), writes it
// once, then parses the text 10 times into a tree and walks each tree; prints the size of the text
// and the totals of the last walk.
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

const Walk = struct {
    objects: u64 = 0,
    arrays: u64 = 0,
    strings: u64 = 0,
    string_bytes: u64 = 0,
    trues: u64 = 0,
    integers: i64 = 0,
    quarters: i64 = 0,

    fn visit(w: *Walk, v: Value) void {
        switch (v) {
            .object => |o| {
                w.objects += 1;
                var it = o.iterator();
                while (it.next()) |e| {
                    w.string_bytes += e.key_ptr.len;
                    w.visit(e.value_ptr.*);
                }
            },
            .array => |a| {
                w.arrays += 1;
                for (a.items) |e| w.visit(e);
            },
            .string => |s| {
                w.strings += 1;
                w.string_bytes += s.len;
            },
            .integer => |i| w.integers +%= i,
            .float => |f| w.quarters += @intFromFloat(f * 4.0),
            .number_string => unreachable, // only for integers beyond i64
            .bool => |b| w.trues += @intFromBool(b),
            .null => {},
        }
    }
};

/// The ten rounds and the totals of the last one.
const Rounds = struct {
    gpa: std.mem.Allocator,
    text: []const u8,
    next: std.atomic.Value(usize) = .init(0),
    last: Walk = .{},
};

/// Takes rounds until none is left: parses the text into the arena of the thread, walks the tree,
/// then empties the arena while keeping its memory for the next round.
fn worker(r: *Rounds) void {
    var arena: std.heap.ArenaAllocator = .init(r.gpa);
    defer arena.deinit();
    while (true) {
        const round = r.next.fetchAdd(1, .monotonic);
        if (round >= 10) return;
        const tree = json.parseFromSliceLeaky(Value, arena.allocator(), r.text, .{}) catch @panic("parse failed");
        var w: Walk = .{};
        w.visit(tree);
        if (round == 9) r.last = w;
        _ = arena.reset(.retain_capacity);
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

    var doc_arena: std.heap.ArenaAllocator = .init(gpa);
    const text = try json.Stringify.valueAlloc(gpa, try build(doc_arena.allocator(), n), .{});
    doc_arena.deinit();

    var rounds: Rounds = .{ .gpa = gpa, .text = text };
    const running = try gpa.alloc(std.Thread, try benchCpu());
    defer gpa.free(running);
    for (running) |*t| t.* = try std.Thread.spawn(.{}, worker, .{&rounds});
    for (running) |t| t.join();
    const last = rounds.last;

    var buf: [256]u8 = undefined;
    const out = try std.fmt.bufPrint(&buf, "bytes={d} objects={d} arrays={d} strings={d} stringBytes={d} trues={d} integers={d} quarters={d}\n", .{
        text.len, last.objects, last.arrays, last.strings, last.string_bytes, last.trues, last.integers, last.quarters,
    });
    _ = std.c.write(1, out.ptr, out.len);
}
