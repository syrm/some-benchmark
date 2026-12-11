// Binary trees, Zig version with arenas, as the C #2 program of the Benchmarks Game with its APR
// pools: each thread allocates its trees one after the other in its own region, a
// std.heap.FixedBufferAllocator (bump allocation, no atomic operation) over a buffer that holds the
// largest tree, emptied after each tree with reset(); BENCH_CPU threads take the depths from an
// atomic counter. The stretch tree and the long lived tree have their regions too. zig-1
// allocates each node with malloc and frees it. (std.heap.ArenaAllocator is not used: it is
// thread-safe since Zig 0.16, so each allocation is an atomic add, 3 times slower here.)
const std = @import("std");

const min_depth = 4;

const backing = std.heap.page_allocator;

/// A region that holds a tree of the given depth (2^(depth + 1) - 1 nodes).
const Region = struct {
    fba: std.heap.FixedBufferAllocator,

    fn init(depth: usize) Region {
        const nodes = (@as(usize, 2) << @intCast(depth)) - 1;
        const buffer = backing.alloc(u8, nodes * @sizeOf(Node)) catch @panic("out of memory");
        return .{ .fba = .init(buffer) };
    }

    fn deinit(r: *Region) void {
        backing.free(r.fba.buffer);
    }
};

const Node = struct {
    left: ?*Node,
    right: ?*Node,

    /// The allocation function of the region is called directly, not through std.mem.Allocator
    /// (an indirect call per node, which the compiler cannot inline).
    fn make(depth: usize, region: *std.heap.FixedBufferAllocator) *Node {
        const memory = std.heap.FixedBufferAllocator.alloc(region, @sizeOf(Node), .of(Node), 0) orelse @panic("out of memory");
        const node: *Node = @ptrCast(@alignCast(memory));
        if (depth == 0) {
            node.* = .{ .left = null, .right = null };
        } else {
            node.* = .{ .left = make(depth - 1, region), .right = make(depth - 1, region) };
        }
        return node;
    }

    fn check(node: *const Node) usize {
        const left = node.left orelse return 1;
        return 1 + left.check() + node.right.?.check();
    }
};

/// The depths min_depth, min_depth + 2... max_depth, taken by the threads from an atomic counter;
/// sums[k] is the check of depth min_depth + 2 * k.
const Depths = struct {
    max_depth: usize,
    sums: [32]usize = @splat(0),
    next: std.atomic.Value(usize) = .init(0),

    fn run(self: *Depths) void {
        var region: Region = .init(self.max_depth);
        defer region.deinit();
        while (true) {
            const k = self.next.fetchAdd(1, .monotonic);
            const depth = min_depth + 2 * k;
            if (depth > self.max_depth) return;
            const iterations = @as(usize, 1) << @intCast(self.max_depth - depth + min_depth);
            var sum: usize = 0;
            for (0..iterations) |_| {
                sum += Node.make(depth, &region.fba).check();
                region.fba.reset();
            }
            self.sums[k] = sum;
        }
    }
};

/// BENCH_CPU (benchmark harness) when it holds a positive number, else the processors available.
fn benchCpu() !usize {
    if (std.c.getenv("BENCH_CPU")) |p| {
        const n = std.fmt.parseInt(usize, std.mem.span(p), 10) catch 0;
        if (n > 0) return n;
    }
    return std.Thread.getCpuCount();
}

var out_buffer: [4096]u8 = undefined;
var out_len: usize = 0;

fn print(comptime format: []const u8, args: anytype) !void {
    out_len += (try std.fmt.bufPrint(out_buffer[out_len..], format, args)).len;
}

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: usize = if (args.len > 1) try std.fmt.parseInt(usize, args[1], 10) else 10;
    const max_depth = @max(min_depth + 2, n);

    {
        const depth = max_depth + 1;
        var stretch: Region = .init(depth);
        defer stretch.deinit();
        try print("stretch tree of depth {d}\t check: {d}\n", .{ depth, Node.make(depth, &stretch.fba).check() });
    }

    var long_lived_region: Region = .init(max_depth);
    defer long_lived_region.deinit();
    const long_lived = Node.make(max_depth, &long_lived_region.fba);

    var depths: Depths = .{ .max_depth = max_depth };
    const count = (max_depth - min_depth) / 2 + 1;
    const threads = try init.gpa.alloc(std.Thread, @min(try benchCpu(), count) - 1);
    for (threads) |*t| t.* = try std.Thread.spawn(.{}, Depths.run, .{&depths});
    depths.run();
    for (threads) |t| t.join();
    for (0..count) |k| {
        const depth = min_depth + 2 * k;
        const iterations = @as(usize, 1) << @intCast(max_depth - depth + min_depth);
        try print("{d}\t trees of depth {d}\t check: {d}\n", .{ iterations, depth, depths.sums[k] });
    }

    try print("long lived tree of depth {d}\t check: {d}\n", .{ max_depth, long_lived.check() });
    _ = std.c.write(1, &out_buffer, out_len);
}
