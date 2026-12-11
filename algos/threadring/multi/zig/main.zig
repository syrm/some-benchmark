// Thread ring, Zig version: Zig has no standard lightweight tasks, so 503 threads (std.Thread)
// linked by channels of capacity 1 (an std.Io.Mutex and two std.Io.Condition each) pass a token
// n times; the thread that receives 0 is written.
const std = @import("std");
const Io = std.Io;

const ring = 503;

const Chan = struct {
    m: Io.Mutex = .init,
    not_empty: Io.Condition = .init,
    not_full: Io.Condition = .init,
    full: bool = false,
    value: u32 = 0,

    fn put(c: *Chan, io: Io, v: u32) void {
        c.m.lockUncancelable(io);
        defer c.m.unlock(io);
        while (c.full) c.not_full.waitUncancelable(io, &c.m);
        c.value = v;
        c.full = true;
        c.not_empty.signal(io);
    }

    fn take(c: *Chan, io: Io) u32 {
        c.m.lockUncancelable(io);
        defer c.m.unlock(io);
        while (!c.full) c.not_empty.waitUncancelable(io, &c.m);
        c.full = false;
        c.not_full.signal(io);
        return c.value;
    }
};

var chans: [ring]Chan = @splat(.{});
var done: Chan = .{};

fn task(io: Io, id: u32) void {
    const in = &chans[id - 1];
    const out = &chans[id % ring];
    while (true) {
        const t = in.take(io);
        if (t == 0) {
            done.put(io, id);
            return;
        }
        out.put(io, t - 1);
    }
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: u32 = if (args.len > 1) try std.fmt.parseInt(u32, args[1], 10) else 5000000;
    for (0..ring) |i| (try std.Thread.spawn(.{}, task, .{ io, @as(u32, @intCast(i + 1)) })).detach();
    chans[0].put(io, n);
    var buf: [64]u8 = undefined;
    var w = Io.File.stdout().writerStreaming(io, &buf);
    try w.interface.print("{d}\n", .{done.take(io)});
    try w.interface.flush();
}
