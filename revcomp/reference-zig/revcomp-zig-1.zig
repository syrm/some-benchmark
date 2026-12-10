// The Computer Language Benchmarks Game reverse-complement, in Zig for the Tenor comparison: no Zig
// program exists on the site nor in hanabi1224/Programming-Language-Benchmarks for this benchmark.
// Port of the Rust #2 program of the site (the Rust Project Developers, Cristi Cobzarenco, TeXitoi,
// Matt Brubeck; Revised BSD license), same algorithm: the sequences are reverse complemented in
// place, swapping one line from each end at a time, and large sequences are halved on whole lines
// into parallel tasks. Rayon's join is replaced by threads down to a fixed depth (the deeper halves
// run in the thread that holds them); the input is read whole and written back whole.

const std = @import("std");

/// Length of a normal line including the terminating \n.
const LINE_LEN: usize = 61;
/// Maximum number of bytes to process in serial.
const SEQUENTIAL_SIZE: usize = 16 * 1024;
/// Depth of the halving that still starts threads (32 tasks per sequence).
const THREAD_DEPTH: u32 = 5;

var table: [256]u8 = undefined;

/// Lookup table to find the complement of a single FASTA code.
fn buildTable() void {
    for (&table, 0..) |*x, i| {
        const c: u8 = @intCast(i);
        x.* = switch (c) {
            'A', 'a' => 'T',
            'C', 'c' => 'G',
            'G', 'g' => 'C',
            'T', 't' => 'A',
            'U', 'u' => 'A',
            'M', 'm' => 'K',
            'R', 'r' => 'Y',
            'W', 'w' => 'W',
            'S', 's' => 'S',
            'Y', 'y' => 'R',
            'K', 'k' => 'M',
            'V', 'v' => 'B',
            'H', 'h' => 'D',
            'D', 'd' => 'H',
            'B', 'b' => 'V',
            'N', 'n' => 'N',
            else => c,
        };
    }
}

/// Split the left `n` items from s and return them as a separate slice.
fn splitOffLeft(s: *[]u8, n: usize) []u8 {
    const k = @min(s.len, n);
    const left = s.*[0..k];
    s.* = s.*[k..];
    return left;
}

/// Split the right `n` items from s and return them as a separate slice.
fn splitOffRight(s: *[]u8, n: usize) []u8 {
    const k = @min(s.len, n);
    const right = s.*[s.len - k ..];
    s.* = s.*[0 .. s.len - k];
    return right;
}

/// Compute the reverse complement for two contiguous chunks without line breaks.
fn reverseChunks(left: []u8, right: []u8) void {
    const n = @min(left.len, right.len);
    for (0..n) |i| {
        const x = left[i];
        const y = right[right.len - 1 - i];
        left[i] = table[y];
        right[right.len - 1 - i] = table[x];
    }
}

/// Compute the reverse complement on chunks from opposite ends of a sequence.
///
/// `left` must start at the beginning of a line. If there are an odd number of
/// bytes, `right` will initially be 1 byte longer than `left`; otherwise they
/// will have equal lengths.
fn reverseComplementLeftRight(left_in: []u8, right_in: []u8, trailing_len: usize, depth: u32) void {
    var left = left_in;
    var right = right_in;
    const len = left.len;
    if (len <= SEQUENTIAL_SIZE or depth >= THREAD_DEPTH) {
        // Each iteration swaps one line from the start of the sequence with one
        // from the end.
        while (left.len > 0 or right.len > 0) {
            // Get the chunk up to the newline in `right`.
            var a = splitOffLeft(&left, trailing_len);
            var b = splitOffRight(&right, trailing_len);
            _ = splitOffRight(&right, 1); // Skip the newline in `right`.

            // If we've reached the middle of the sequence here and there is an
            // odd number of bytes remaining, the odd one will be on the right.
            if (b.len > a.len) {
                const mid = splitOffLeft(&b, 1);
                mid[0] = table[mid[0]];
            }

            reverseChunks(a, b);

            // Get the chunk up to the newline in `left`.
            const n = LINE_LEN - 1 - trailing_len;
            a = splitOffLeft(&left, n);
            b = splitOffRight(&right, n);
            _ = splitOffLeft(&left, 1); // Skip the newline in `left`.

            // If we've reached the middle of the sequence and there is an odd
            // number of bytes remaining, the odd one will now be on the left.
            if (a.len > b.len) {
                const mid = splitOffRight(&a, 1);
                mid[0] = table[mid[0]];
            }

            reverseChunks(a, b);
        }
    } else {
        // Divide large chunks in half and give one half to another thread.
        const line_count = len / LINE_LEN;
        const mid = line_count / 2 * LINE_LEN; // Split on a whole number of lines.

        const left1 = splitOffLeft(&left, mid);
        const right1 = splitOffRight(&right, mid);
        if (!takeThread()) {
            reverseComplementLeftRight(left1, right1, trailing_len, depth + 1);
            reverseComplementLeftRight(left, right, trailing_len, depth + 1);
            return;
        }
        const other = std.Thread.spawn(.{}, splitHalf, .{ left1, right1, trailing_len, depth + 1 }) catch {
            giveThread();
            reverseComplementLeftRight(left1, right1, trailing_len, depth + 1);
            reverseComplementLeftRight(left, right, trailing_len, depth + 1);
            return;
        };
        reverseComplementLeftRight(left, right, trailing_len, depth + 1);
        other.join();
    }
}

/// Threads that may still be started besides the main one: BENCH_CPU - 1 (benchmark harness),
/// unlimited without it. A task that gets no thread runs on the current one.
var spare_threads = std.atomic.Value(usize).init(std.math.maxInt(usize));

fn takeThread() bool {
    var n = spare_threads.load(.monotonic);
    while (n > 0) {
        n = spare_threads.cmpxchgWeak(n, n - 1, .monotonic, .monotonic) orelse return true;
    }
    return false;
}

fn giveThread() void {
    _ = spare_threads.fetchAdd(1, .monotonic);
}

fn splitHalf(left: []u8, right: []u8, trailing_len: usize, depth: u32) void {
    defer giveThread();
    reverseComplementLeftRight(left, right, trailing_len, depth);
}

fn sequenceThread(seq: []u8) void {
    defer giveThread();
    reverseComplement(seq);
}

/// Compute the reverse complement of one sequence (its lines, the last newline included).
fn reverseComplement(seq_in: []u8) void {
    const len = seq_in.len - 1;
    const seq = seq_in[0..len]; // Drop the last newline
    const trailing_len = len % LINE_LEN;
    reverseComplementLeftRight(seq[0 .. len / 2], seq[len / 2 ..], trailing_len, 0);
}

pub fn main(init: std.process.Init) !void {
    buildTable();
    if (std.c.getenv("BENCH_CPU")) |p| {
        const n = std.fmt.parseInt(usize, std.mem.span(p), 10) catch 0;
        if (n > 0) spare_threads.store(n - 1, .monotonic);
    }
    var stdin_buffer: [1 << 16]u8 = undefined;
    var stdin_reader = std.Io.File.stdin().readerStreaming(init.io, &stdin_buffer);
    const input = try stdin_reader.interface.allocRemaining(std.heap.c_allocator, .unlimited);

    // One thread per sequence; each sequence starts after its header line and ends before the
    // next '>' (or at the end of the input).
    var threads: [64]std.Thread = undefined;
    var thread_count: usize = 0;
    var pos: usize = 0;
    while (pos < input.len) {
        const header_end = std.mem.indexOfScalarPos(u8, input, pos, '\n') orelse input.len;
        const start = header_end + 1;
        const end = std.mem.indexOfScalarPos(u8, input, start, '>') orelse input.len;
        if (end > start) {
            if (takeThread()) {
                threads[thread_count] = try std.Thread.spawn(.{}, sequenceThread, .{input[start..end]});
                thread_count += 1;
            } else {
                reverseComplement(input[start..end]);
            }
        }
        pos = end;
    }
    for (threads[0..thread_count]) |t| t.join();

    var stdout_buffer: [1 << 16]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writerStreaming(init.io, &stdout_buffer);
    try stdout_writer.interface.writeAll(input);
    try stdout_writer.interface.flush();
}
