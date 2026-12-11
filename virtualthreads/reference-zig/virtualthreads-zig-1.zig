// Virtual threads benchmark, Zig version: the std.Io.Evented green threads of Zig 0.17 do not build on
// Linux, so as the C program this one brings its own M:1 scheduler (one carrier thread, FIFO ready
// queue, binary heap of deadlines) on fibers of 8 KiB switched by the context switch of the standard
// library (std.Io.fiber: x86-64, ARM64 and RISC-V, on Linux, macOS and Windows).
// n fibers each yield 10 times, sleep 1 ms, then add their index to a sum; main waits for all.
const std = @import("std");
const builtin = @import("builtin");
const fiber = std.Io.fiber;

/// The switch of std.Io.fiber, behind a call: its list of clobbered registers leaves out x18 on ARM64
/// (reserved on macOS and Windows, but a temporary register on Linux), so a value kept there across
/// an inlined switch could be overwritten by the other fiber. Across a call, the compiler keeps
/// nothing in the temporary registers.
noinline fn contextSwitch(old: *fiber.Context, new: *fiber.Context) void {
    _ = fiber.contextSwitch(&.{ .old = old, .new = new });
}

const stack_size = 8 * 1024;

const Task = struct {
    context: fiber.Context,
    index: i64,
    deadline: i64,
};

var scheduler: fiber.Context = undefined;
var current: *Task = undefined;
var finished: bool = false;
var ready: []*Task = undefined;
var ready_head: usize = 0;
var ready_tail: usize = 0;
var heap: []*Task = undefined;
var heap_len: usize = 0;
var sum: i64 = 0;

var io: std.Io = undefined;

fn now() i64 {
    return @intCast(std.Io.Timestamp.now(io, .awake).toNanoseconds());
}

fn pushReady(t: *Task) void {
    ready[ready_tail % ready.len] = t;
    ready_tail += 1;
}

fn heapPush(t: *Task) void {
    var i = heap_len;
    heap_len += 1;
    heap[i] = t;
    while (i > 0) {
        const p = (i - 1) / 2;
        if (heap[p].deadline <= heap[i].deadline) break;
        std.mem.swap(*Task, &heap[p], &heap[i]);
        i = p;
    }
}

fn heapPop() *Task {
    const top = heap[0];
    heap_len -= 1;
    heap[0] = heap[heap_len];
    var i: usize = 0;
    while (true) {
        const l = 2 * i + 1;
        const r = l + 1;
        var m = i;
        if (l < heap_len and heap[l].deadline < heap[m].deadline) m = l;
        if (r < heap_len and heap[r].deadline < heap[m].deadline) m = r;
        if (m == i) break;
        std.mem.swap(*Task, &heap[m], &heap[i]);
        i = m;
    }
    return top;
}

fn toScheduler() void {
    contextSwitch(&current.context, &scheduler);
}

fn yieldTask() void {
    pushReady(current);
    toScheduler();
}

fn sleepTask(ms: i64) void {
    current.deadline = now() + ms * std.time.ns_per_ms;
    heapPush(current);
    toScheduler();
}

fn body() callconv(.c) noreturn {
    const t = current; // set by the scheduler before it enters the fiber
    for (0..10) |_| yieldTask();
    sleepTask(1);
    sum += t.index;
    finished = true;
    toScheduler();
    unreachable;
}

/// A context that starts `entry` on a stack whose end is `stack_end` (aligned on 16 bytes). The
/// first switch jumps to a plain function: no assembly, only the registers of each processor.
fn start(stack_end: usize, entry: *const fn () callconv(.c) noreturn) fiber.Context {
    // 64 bytes left above the first frame (the 32-byte home area of a Windows x64 call).
    const top = stack_end - 64;
    return switch (builtin.cpu.arch) {
        // At the entry of a function, rsp + 8 is a multiple of 16 (as after a call).
        .x86_64 => .{ .rsp = top - 8, .rbp = 0, .rip = @intFromPtr(entry) },
        .aarch64, .riscv64 => .{ .sp = top, .fp = 0, .pc = @intFromPtr(entry) },
        else => @compileError("std.Io.fiber does not support this processor"),
    };
}

pub fn main(init: std.process.Init) !void {
    io = init.io;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: usize = if (args.len > 1) try std.fmt.parseInt(usize, args[1], 10) else 100000;

    const pa = std.heap.page_allocator;
    ready = try pa.alloc(*Task, n + 1);
    heap = try pa.alloc(*Task, n);
    const tasks = try pa.alloc(Task, n);
    const stacks = try pa.alignedAlloc(u8, .fromByteUnits(4096), n * stack_size);
    // Only the page in use at the top of each stack is backed: no transparent huge pages (Linux).
    if (builtin.os.tag == .linux) std.posix.madvise(stacks.ptr, stacks.len, std.posix.MADV.NOHUGEPAGE) catch {};
    for (tasks, 0..) |*t, i| {
        // Tops of stack shifted by 64 bytes per fiber (8 KiB apart, they would share the same L1 sets).
        const end = @intFromPtr(stacks.ptr) + (i + 1) * stack_size - (i % 32) * 64;
        t.* = .{
            .context = start(end, &body),
            .index = @intCast(i),
            .deadline = 0,
        };
        pushReady(t);
    }

    var done: usize = 0;
    while (done < n) {
        while (heap_len > 0 and heap[0].deadline <= now()) pushReady(heapPop());
        if (ready_head != ready_tail) {
            current = ready[ready_head % ready.len];
            ready_head += 1;
            contextSwitch(&scheduler, &current.context);
            if (finished) {
                finished = false;
                done += 1;
            }
        } else if (heap_len > 0) {
            const wait = heap[0].deadline - now();
            if (wait > 0) try io.sleep(.fromNanoseconds(wait), .awake);
        }
    }

    var buf: [64]u8 = undefined;
    const text = try std.fmt.bufPrint(&buf, "virtual threads: {d}, sum: {d}\n", .{ n, sum });
    try std.Io.File.stdout().writeStreamingAll(io, text);
}
