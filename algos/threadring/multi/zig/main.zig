// Thread ring, Zig version: Zig has no usable standard lightweight tasks (std.Io.Evented does not
// compile in Zig 0.17.1), so libuv, the reference event loop of C, called by direct link like
// libzstd in zstd, with its default loop on one thread. 503 tasks, each a libuv timer driven by
// its callback, linked by channels of capacity 1, pass a token n times: writing into a channel
// stores the token and wakes its reader (a timer of 0 ms, run at a later turn of the loop); the
// task that receives 0 is written. uv_run returns once no task is woken.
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

const ring = 503;

const Chan = struct {
    full: bool = false,
    value: u32 = 0,
    reader: *Task = undefined,

    fn put(c: *Chan, v: u32) void {
        // shortcut: one token circulates, so a writer never finds its channel full; a queue of
        // waiting writers would be needed for more tokens.
        if (c.full) @panic("channel full");
        c.value = v;
        c.full = true;
        _ = uv_timer_start(c.reader.timer, run, 0, 0);
    }
};

const Task = struct { timer: *Timer, id: u32, in: *Chan, out: *Chan };

var tasks: [ring]Task = undefined;
var chans: [ring]Chan = @splat(.{});
var done: u32 = 0;

fn run(timer: *Timer) callconv(.c) void {
    const t: *Task = @ptrCast(@alignCast(uv_handle_get_data(timer)));
    const token = t.in.value;
    t.in.full = false;
    if (token == 0) done = t.id else t.out.put(token - 1);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: u32 = if (args.len > 1) try std.fmt.parseInt(u32, args[1], 10) else 5000000;
    const loop = uv_default_loop();
    const size = std.mem.alignForward(usize, uv_handle_size(UV_TIMER), 16);
    const timers = try init.gpa.alignedAlloc(u8, .@"16", ring * size);
    for (&tasks, 0..) |*t, i| { // task i + 1 reads channel i and writes channel i + 1
        t.* = .{ .timer = @ptrCast(&timers[i * size]), .id = @intCast(i + 1), .in = &chans[i], .out = &chans[(i + 1) % ring] };
        _ = uv_timer_init(loop, t.timer);
        uv_handle_set_data(t.timer, t);
        chans[i].reader = t;
    }
    chans[0].put(n);
    _ = uv_run(loop, UV_RUN_DEFAULT);
    var buf: [64]u8 = undefined;
    var w = Io.File.stdout().writerStreaming(io, &buf);
    try w.interface.print("{d}\n", .{done});
    try w.interface.flush();
}
