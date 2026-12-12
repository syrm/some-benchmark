// k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
// tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time, one job each taken by BENCH_CPU
// std.Threads from an atomic counter, longest k first; each job writes its lines into a
// std.Io.Writer.Allocating, printed in order at the end. Every k-mer coded on 2 bits per
// nucleotide in a 64-bit key and counted in the standard hash table (std.AutoHashMap(u64, u32)).

const std = @import("std");

const Table = std.AutoHashMap(u64, u32);

fn code(c: u8) u64 {
    return switch (c) {
        'A' => 0,
        'C' => 1,
        'G' => 2,
        else => 3,
    };
}

fn count(seq: []const u8, k: usize, first: usize, last: usize, table: *Table) !void {
    for (first..last) |i| {
        var key: u64 = 0;
        for (0..k) |j| key = key * 4 + code(seq[i + j]);
        const entry = try table.getOrPut(key);
        if (!entry.found_existing) entry.value_ptr.* = 0;
        entry.value_ptr.* += 1;
    }
}

fn tableOf(seq: []const u8, k: usize) !Table {
    var table = Table.init(std.heap.c_allocator);
    if (seq.len >= k) try count(seq, k, 0, seq.len - k + 1, &table);
    return table;
}

const Entry = struct { key: u64, count: u32 };

fn before(_: void, a: Entry, b: Entry) bool {
    if (a.count != b.count) return a.count > b.count;
    return a.key < b.key;
}

fn frequencies(out: *std.Io.Writer, seq: []const u8, k: usize) !void {
    var table = try tableOf(seq, k);
    defer table.deinit();
    var entries: std.ArrayList(Entry) = .empty;
    defer entries.deinit(std.heap.c_allocator);
    var it = table.iterator();
    while (it.next()) |e| try entries.append(std.heap.c_allocator, .{ .key = e.key_ptr.*, .count = e.value_ptr.* });
    std.mem.sort(Entry, entries.items, {}, before);
    const total: f64 = @floatFromInt(seq.len - k + 1);
    for (entries.items) |e| {
        var text: [32]u8 = undefined;
        for (0..k) |j| text[j] = "ACGT"[@intCast((e.key >> @intCast(2 * (k - 1 - j))) & 3)];
        try out.print("{s} {d:.3}\n", .{ text[0..k], 100.0 * @as(f64, @floatFromInt(e.count)) / total });
    }
    try out.writeAll("\n");
}

fn occurrences(out: *std.Io.Writer, seq: []const u8, motif: []const u8) !void {
    var table = try tableOf(seq, motif.len);
    defer table.deinit();
    var key: u64 = 0;
    for (motif) |c| key = key * 4 + code(c);
    try out.print("{d}\t{s}\n", .{ table.get(key) orelse 0, motif });
}

const motifs = [_][]const u8{ "GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT" };

/// Job j: frequencies(1), frequencies(2), then the five motifs, each into its own text.
const Jobs = struct {
    seq: []const u8,
    next: std.atomic.Value(usize) = .init(0),
    texts: [7]std.Io.Writer.Allocating = undefined,
};

/// Takes jobs, longest k first, until none is left.
fn worker(jobs: *Jobs) void {
    while (true) {
        const i = jobs.next.fetchAdd(1, .monotonic);
        if (i >= 7) return;
        const j = 6 - i;
        const out = &jobs.texts[j].writer;
        (if (j < 2) frequencies(out, jobs.seq, j + 1) else occurrences(out, jobs.seq, motifs[j - 2])) catch @panic("out of memory");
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
    var stdin_buffer: [1 << 16]u8 = undefined;
    var stdin_reader = std.Io.File.stdin().readerStreaming(init.io, &stdin_buffer);
    const input = try stdin_reader.interface.allocRemaining(std.heap.c_allocator, .unlimited);
    const seq = try std.heap.c_allocator.alloc(u8, input.len);
    var len: usize = 0;
    var inside = false;
    var lines = std.mem.splitScalar(u8, input, '\n');
    while (lines.next()) |line| {
        if (line.len > 0 and line[0] == '>') {
            if (inside) break;
            inside = std.mem.startsWith(u8, line, ">THREE");
        } else if (inside) {
            for (line) |c| {
                seq[len] = std.ascii.toUpper(c);
                len += 1;
            }
        }
    }
    var stdout_buffer: [1 << 16]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writerStreaming(init.io, &stdout_buffer);
    const out = &stdout_writer.interface;
    var jobs: Jobs = .{ .seq = seq[0..len] };
    for (&jobs.texts) |*t| t.* = .init(std.heap.c_allocator);
    const running = try std.heap.c_allocator.alloc(std.Thread, try benchCpu());
    defer std.heap.c_allocator.free(running);
    for (running) |*t| t.* = try std.Thread.spawn(.{}, worker, .{&jobs});
    for (running) |t| t.join();
    for (&jobs.texts) |*t| {
        try out.writeAll(t.written());
        t.deinit();
    }
    try out.flush();
}
