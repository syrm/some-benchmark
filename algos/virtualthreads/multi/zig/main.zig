// Virtual threads benchmark, Zig version: Zig has no standard lightweight tasks, so n threads
// (std.Thread, detached) each yield 10 times, sleep 1 ms, then add their index to an atomic sum;
// main waits for all of them with a counter under an std.Io.Mutex and an std.Io.Condition.
const std = @import("std");
const Io = std.Io;

var sum: std.atomic.Value(u64) = .init(0);
var m: Io.Mutex = .init;
var all_done: Io.Condition = .init;
var remaining: usize = 0;

fn task(io: Io, i: u64) void {
    for (0..10) |_| std.Thread.yield() catch {};
    io.sleep(.fromMilliseconds(1), .awake) catch {};
    _ = sum.fetchAdd(i, .monotonic);
    m.lockUncancelable(io);
    defer m.unlock(io);
    remaining -= 1;
    if (remaining == 0) all_done.signal(io);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: usize = if (args.len > 1) try std.fmt.parseInt(usize, args[1], 10) else 100000;
    remaining = n;
    for (0..n) |i| (try std.Thread.spawn(.{}, task, .{ io, @as(u64, i) })).detach();
    m.lockUncancelable(io);
    while (remaining > 0) all_done.waitUncancelable(io, &m);
    m.unlock(io);
    var buf: [128]u8 = undefined;
    var w = Io.File.stdout().writerStreaming(io, &buf);
    try w.interface.print("virtual threads: {d}, sum: {d}\n", .{ n, sum.load(.monotonic) });
    try w.interface.flush();
}
