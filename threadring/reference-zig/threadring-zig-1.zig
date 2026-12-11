// Thread ring, Zig version: the std.Io.Evented green threads of Zig 0.17 do not build on Linux, so as
// the C program (Win32 fibers) 503 fibers of 64 KiB on one thread, switched by the context switch of
// the standard library (std.Io.fiber: x86-64, ARM64 and RISC-V, on Linux, macOS and Windows), hand
// the token directly to the next fiber (no queue: the cheapest possible hop). The fiber that
// receives 0 is written.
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

const ring = 503;
const stack_size = 64 * 1024;

var contexts: [ring]fiber.Context = undefined;
var main_context: fiber.Context = undefined;
/// The fiber being entered: a fiber reads its number there when it starts.
var current: usize = 0;
var token: u32 = 0;
var winner: usize = 0;

fn switchTo(from: *fiber.Context, to: usize) void {
    current = to;
    contextSwitch(from, &contexts[to]);
}

fn linkBody() callconv(.c) noreturn {
    const id = current;
    const next = (id + 1) % ring;
    while (true) {
        if (token == 0) {
            winner = id + 1;
            contextSwitch(&contexts[id], &main_context);
        }
        token -= 1;
        switchTo(&contexts[id], next);
    }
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
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    token = if (args.len > 1) try std.fmt.parseInt(u32, args[1], 10) else 5000000;

    const stacks = try std.heap.page_allocator.alignedAlloc(u8, .@"16", ring * stack_size);
    for (0..ring) |i| {
        // Ends of stack shifted by 64 bytes per fiber: 64 KiB apart, they would share the same L1 sets.
        const end = @intFromPtr(stacks.ptr) + (i + 1) * stack_size - (i % 64) * 64;
        contexts[i] = start(end, &linkBody);
    }
    switchTo(&main_context, 0);

    var buf: [24]u8 = undefined;
    const text = try std.fmt.bufPrint(&buf, "{d}\n", .{winner});
    try std.Io.File.stdout().writeStreamingAll(init.io, text);
}
