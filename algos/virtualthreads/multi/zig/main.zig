// Virtual threads benchmark, Zig version: Zig has no usable standard lightweight tasks
// (std.Io.Evented does not compile in Zig 0.17.1), so libuv, the reference event loop of C, called
// by direct link like libzstd in zstd, with its default loop on one thread. A task is a libuv timer
// driven by its callback: it yields 10 times (a timer of 0 ms, run at a later turn of the loop,
// behind the other ready tasks), sleeps 1 ms (a timer of 1 ms), then adds its index to the sum (one
// thread: a plain sum). All the tasks are started before the loop runs; uv_run returns once none
// is left.
const std = @import("std");
const Io = std.Io;

// The libuv API used here; a timer is an opaque block of uv_handle_size(UV_TIMER) bytes.
const Loop = opaque {};
const Timer = opaque {};
const UV_TIMER: c_int = 13;
const UV_RUN_DEFAULT: c_int = 0;
extern fn uv_default_loop() *Loop;
extern fn uv_handle_size(handle_type: c_int) usize;
extern fn uv_timer_init(loop: *Loop, timer: *Timer) c_int;
extern fn uv_timer_start(timer: *Timer, cb: *const fn (*Timer) callconv(.c) void, timeout: u64, repeat: u64) c_int;
extern fn uv_handle_set_data(handle: *Timer, data: ?*anyopaque) void;
extern fn uv_handle_get_data(handle: *const Timer) ?*anyopaque;
extern fn uv_run(loop: *Loop, mode: c_int) c_int;

const Task = struct { i: u64, yields: u32 };

var sum: u64 = 0;

fn step(timer: *Timer) callconv(.c) void {
    const t: *Task = @ptrCast(@alignCast(uv_handle_get_data(timer)));
    if (t.yields < 10) {
        t.yields += 1;
        _ = uv_timer_start(timer, step, 0, 0);
    } else if (t.yields == 10) {
        t.yields += 1;
        _ = uv_timer_start(timer, step, 1, 0);
    } else {
        sum += t.i;
    }
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: usize = if (args.len > 1) try std.fmt.parseInt(usize, args[1], 10) else 100000;
    const loop = uv_default_loop();
    const size = std.mem.alignForward(usize, uv_handle_size(UV_TIMER), 16);
    const timers = try init.gpa.alignedAlloc(u8, .@"16", n * size);
    const tasks = try init.gpa.alloc(Task, n);
    for (tasks, 0..) |*t, i| {
        const timer: *Timer = @ptrCast(&timers[i * size]);
        _ = uv_timer_init(loop, timer);
        uv_handle_set_data(timer, t);
        t.* = .{ .i = i, .yields = 1 }; // the first yield
        _ = uv_timer_start(timer, step, 0, 0);
    }
    _ = uv_run(loop, UV_RUN_DEFAULT);
    var buf: [128]u8 = undefined;
    var w = Io.File.stdout().writerStreaming(io, &buf);
    try w.interface.print("virtual threads: {d}, sum: {d}\n", .{ n, sum });
    try w.interface.flush();
}
