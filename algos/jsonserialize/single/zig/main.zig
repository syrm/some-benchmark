// jsonserialize, single-threaded, the plain algorithm of the single-thread table (see single/README.md),
// Zig version: std.json.Value trees of the standard library
// (objects are ArrayHashMaps that keep the members in insertion order, like every other version).
// 10 times, builds the document of n records (single/README.md) and writes
// it in compact form with std.json.Stringify; prints the size and the CRC-32 (IEEE) of the last text.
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

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: u64 = if (args.len > 1) try std.fmt.parseInt(u64, args[1], 10) else 1000;
    const gpa = init.gpa;

    var text: []u8 = &.{};
    for (0..10) |_| {
        var arena: std.heap.ArenaAllocator = .init(gpa);
        defer arena.deinit();
        const document = try build(arena.allocator(), n);
        gpa.free(text);
        text = try json.Stringify.valueAlloc(gpa, document, .{});
    }

    var buf: [64]u8 = undefined;
    const out = try std.fmt.bufPrint(&buf, "bytes={d} crc32={d}\n", .{ text.len, std.hash.Crc32.hash(text) });
    _ = std.c.write(1, out.ptr, out.len);
}
