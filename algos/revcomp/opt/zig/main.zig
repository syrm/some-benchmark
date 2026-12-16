// reverse-complement, opt table (SPEC.md §5.4, annex A.12): the single program's algorithm and
// structure (the whole input read into one buffer by allocRemaining, each sequence compacted in
// place after its header line, one COMP lookup per nucleotide read from the end, each sequence
// written in one writeAll), with standard threads in a free split (family 1) and processing
// overlapped with the splitting into lines, which opt allows: once a sequence is complete, a thread
// fills and writes it, with its header, while the main thread compacts the next one; each such
// thread is joined before the next starts, so the output keeps the input's order. The output lines
// of a sequence are split into contiguous runs, one per thread, the calling thread taking the last.
// At most BENCH_CPU threads: T-1 fill a sequence while the main thread compacts the next, T fill
// the last one; with one, everything runs in turn on the main thread.

const std = @import("std");

const LINE = 60;

var comp: [256]u8 = undefined;

// Output lines first..last-1 of the reverse complement of seq.
fn fill(seq: []const u8, out: []u8, first: usize, last: usize) void {
    const len = seq.len;
    for (first..last) |l| {
        const end = @min(LINE * (l + 1), len);
        for (LINE * l..end) |i| out[i + l] = comp[seq[len - 1 - i]];
        out[end + l] = '\n';
    }
}

// BENCH_CPU when it holds a positive integer, else the number of logical processors.
fn threads(environ: *std.process.Environ.Map) !usize {
    if (environ.get("BENCH_CPU")) |s| {
        const t = std.fmt.parseInt(usize, s, 10) catch 0;
        if (t > 0) return t;
    }
    return std.Thread.getCpuCount();
}

// Writes header, then the reverse complement of seq filled by nt threads, the calling one included.
fn flush(out: *std.Io.Writer, header: []const u8, seq: []const u8, nt: usize) !void {
    const lines = (seq.len + LINE - 1) / LINE;
    const buffer = try std.heap.c_allocator.alloc(u8, seq.len + lines);
    defer std.heap.c_allocator.free(buffer);
    const helpers = try std.heap.c_allocator.alloc(std.Thread, nt - 1);
    defer std.heap.c_allocator.free(helpers);
    {
        var spawned: usize = 0;
        defer for (helpers[0..spawned]) |t| t.join();
        while (spawned < helpers.len) : (spawned += 1) {
            helpers[spawned] = try std.Thread.spawn(.{}, fill, .{ seq, buffer, lines * spawned / nt, lines * (spawned + 1) / nt });
        }
        fill(seq, buffer, lines * (nt - 1) / nt, lines);
    }
    try out.writeAll(header);
    try out.writeAll(buffer);
}

// The writer thread: flush, its result kept for the main thread.
fn writeSeq(result: *anyerror!void, out: *std.Io.Writer, header: []const u8, seq: []const u8, nt: usize) void {
    result.* = flush(out, header, seq, nt);
}

pub fn main(init: std.process.Init) !void {
    const nt = try threads(init.environ_map);
    for (&comp, 0..) |*c, i| c.* = @intCast(i);
    for ("ACBDGHKMNSRUTWVYacbdghkmnsrutwvy", "TGVHCDMKNSYAAWBRTGVHCDMKNSYAAWBR") |f, t| comp[f] = t;
    var stdin_buffer: [1 << 16]u8 = undefined;
    var stdin_reader = std.Io.File.stdin().readerStreaming(init.io, &stdin_buffer);
    const input = try stdin_reader.interface.allocRemaining(std.heap.c_allocator, .unlimited);
    defer std.heap.c_allocator.free(input);
    var stdout_buffer: [1 << 16]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writerStreaming(init.io, &stdout_buffer);
    const out = &stdout_writer.interface;
    // The current sequence: its header line in input[header..start], compacted in
    // input[start..end]; null before the first header line.
    var seq: ?struct { header: usize, start: usize, end: usize } = null;
    // The thread that fills and writes the previous sequence, and its result.
    var writer: ?std.Thread = null;
    var written: anyerror!void = {};
    var pos: usize = 0;
    while (pos < input.len) {
        const eol = std.mem.findScalarPos(u8, input, pos, '\n') orelse input.len;
        const next = @min(eol + 1, input.len);
        if (input[pos] == '>') {
            if (seq) |s| {
                if (writer) |w| {
                    w.join();
                    writer = null;
                    try written;
                }
                if (nt > 1) {
                    writer = try std.Thread.spawn(.{}, writeSeq, .{ &written, out, input[s.header..s.start], input[s.start..s.end], nt - 1 });
                } else {
                    try flush(out, input[s.header..s.start], input[s.start..s.end], 1);
                }
            }
            seq = .{ .header = pos, .start = next, .end = next };
        } else if (seq) |*s| {
            @memmove(input[s.end..][0 .. eol - pos], input[pos..eol]);
            s.end += eol - pos;
        }
        pos = next;
    }
    if (writer) |w| {
        w.join();
        try written;
    }
    if (seq) |s| try flush(out, input[s.header..s.start], input[s.start..s.end], nt);
    try out.flush();
}
