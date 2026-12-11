// Benchmarks Game fasta, multithreaded without any sequential section: a port to Zig of the Rust
// program reference-rust/fasta-rust-jump (itself a port of the Tenor program src-threads-jump),
// same algorithm (not a Benchmarks Game program).
//
// The random sequences are cut into blocks of 16384 lines and each block computes the generator
// state at its start by an exact jump-ahead (the generator is an affine map modulo IM, so n steps
// are one affine map, composed by squaring). Inside a block: 12-lane LCG with the 12-step jump and
// a selection table (one load per nucleotide). Worker threads (BENCH_CPU, else the available
// processors) take the blocks in turn; only the output is ordered: a block is written after the
// previous one, and its writer wakes only the worker of the next block (the libc mutexes and
// condition variables, as the C port).
const std = @import("std");
const c = std.c;

const IM: u32 = 139968;
const IA: u32 = 3877;
const IC: u32 = 29573;
// Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^32 before the %).
const A12: u32 = 2449;
const C12: u32 = 133476;
// Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
const INV_IA: u32 = 80941;
const LINE = 60;
const BLOCK_LINES = 16384;
const BLOCK = BLOCK_LINES * LINE;
const REPEAT_TILES = 16;
const MAX_THREADS = 256;

const ALU = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" ++
    "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" ++
    "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" ++
    "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" ++
    "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" ++
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" ++
    "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

const allocator = std.heap.c_allocator;

fn writeAll(bytes: []const u8) void {
    var rest = bytes;
    while (rest.len > 0) {
        const w = c.write(1, rest.ptr, rest.len);
        if (w <= 0) std.process.exit(1);
        rest = rest[@intCast(w)..];
    }
}

/// Previous LCG state: inverse of s -> (s * IA + IC) % IM.
fn prevSeed(s: u32) u32 {
    return @intCast((@as(u64, s) + (IM - IC)) * INV_IA % IM);
}

/// The generator state n steps after s: the affine map s -> (IA * s + IC) % IM applied n times.
fn jump(s: u32, steps: u64) u32 {
    var a: u64 = 1;
    var k: u64 = 0;
    var ba: u64 = IA;
    var bc: u64 = IC;
    var n = steps;
    while (n > 0) : (n >>= 1) {
        if (n & 1 == 1) {
            a = ba * a % IM;
            k = (ba * k + bc) % IM;
        }
        bc = (ba * bc + bc) % IM;
        ba = ba * ba % IM;
    }
    return @intCast((a * s + k) % IM);
}

/// Nucleotide selected for each generator output r: the first symbol whose cumulative
/// probability exceeds r / IM (the last symbol if none does).
fn selectionTable(symbols: []const u8, probabilities: []const f64) ![]u8 {
    const table = try allocator.alloc(u8, IM);
    var sum = probabilities[0];
    var j: usize = 0;
    for (table, 0..) |*slot, i| {
        const r = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(IM));
        while (j + 1 < symbols.len and r >= sum) {
            j += 1;
            sum += probabilities[j];
        }
        slot.* = symbols[j];
    }
    return table;
}

/// The ALU sequence repeated over count nucleotides, in lines of 60.
fn repeat(header: []const u8, count: usize) !void {
    writeAll(header);
    const len = ALU.len;
    const period_bytes = len * (LINE + 1);
    const tiled = try allocator.alloc(u8, period_bytes * REPEAT_TILES);
    defer allocator.free(tiled);
    var p: usize = 0;
    for (0..len) |line| {
        for (0..LINE) |k| {
            tiled[p] = ALU[(line * LINE + k) % len];
            p += 1;
        }
        tiled[p] = '\n';
        p += 1;
    }
    for (1..REPEAT_TILES) |t| @memcpy(tiled[t * period_bytes ..][0..period_bytes], tiled[0..period_bytes]);
    const periods = count / (len * LINE);
    for (0..periods / REPEAT_TILES) |_| writeAll(tiled);
    writeAll(tiled[0 .. periods % REPEAT_TILES * period_bytes]);
    const rest = count - periods * len * LINE;
    writeAll(tiled[0 .. rest + rest / LINE]);
    if (rest % LINE != 0) writeAll("\n");
}

/// Fills lines of 60 nucleotides (each followed by its newline, already in place) that follow
/// state s: 12 independent lanes, each advanced by the 12-step jump.
fn fillLines(buffer: []u8, lines: usize, s: u32, table: *const [IM]u8) void {
    var lanes: [12]u32 = undefined;
    lanes[11] = s;
    var j: usize = 11;
    while (j > 0) : (j -= 1) lanes[j - 1] = prevSeed(lanes[j]);
    for (0..lines) |l| {
        const line = buffer[l * (LINE + 1) ..][0..LINE];
        var g: usize = 0;
        while (g < LINE) : (g += 12) {
            inline for (0..12) |k| {
                lanes[k] = (lanes[k] * A12 + C12) % IM;
                line[g + k] = table[lanes[k]];
            }
        }
    }
}

/// One random sequence, shared by its workers.
const Sequence = struct {
    seed: u32,
    count: usize,
    blocks: usize,
    table: *const [IM]u8,
    workers: usize,
    next: usize = 0, // block whose turn it is to be written
    locks: [MAX_THREADS]c.pthread_mutex_t = @splat(c.PTHREAD_MUTEX_INITIALIZER),
    signals: [MAX_THREADS]c.pthread_cond_t = @splat(c.PTHREAD_COND_INITIALIZER),
};

fn work(q: *Sequence, first: usize) void {
    const buffer = allocator.alloc(u8, BLOCK_LINES * (LINE + 1)) catch std.process.exit(1);
    defer allocator.free(buffer);
    for (0..BLOCK_LINES) |l| buffer[l * (LINE + 1) + LINE] = '\n';
    var b = first;
    while (b < q.blocks) : (b += q.workers) {
        const start = b * BLOCK;
        const len: usize = @min(q.count - start, BLOCK); // usize: @min would give a narrower type
        const s = jump(q.seed, start);
        const lines = len / LINE;
        var bytes = lines * (LINE + 1);
        fillLines(buffer, lines, s, q.table);
        const rem = len - lines * LINE;
        if (rem > 0) {
            // Last block only: the final partial line, one step at a time.
            var t = jump(s, lines * LINE);
            for (0..rem) |i| {
                t = (t * IA + IC) % IM;
                buffer[bytes + i] = q.table[t];
            }
            buffer[bytes + rem] = '\n';
            bytes += rem + 1;
        }
        _ = c.pthread_mutex_lock(&q.locks[first]);
        while (@atomicLoad(usize, &q.next, .acquire) != b) _ = c.pthread_cond_wait(&q.signals[first], &q.locks[first]);
        _ = c.pthread_mutex_unlock(&q.locks[first]);
        // Only the worker of block b gets here while next == b.
        writeAll(buffer[0..bytes]);
        const after = (b + 1) % q.workers;
        _ = c.pthread_mutex_lock(&q.locks[after]);
        @atomicStore(usize, &q.next, b + 1, .release);
        _ = c.pthread_cond_signal(&q.signals[after]);
        _ = c.pthread_mutex_unlock(&q.locks[after]);
    }
}

/// Writes count nucleotides drawn from table, after generator state seed, with threads workers.
fn random(header: []const u8, seed: u32, count: usize, table: []const u8, threads: usize) !void {
    writeAll(header);
    const blocks = (count + BLOCK - 1) / BLOCK;
    const n: usize = @min(threads, blocks, MAX_THREADS);
    if (n == 0) return;
    const q = try allocator.create(Sequence);
    defer allocator.destroy(q);
    q.* = .{ .seed = seed, .count = count, .blocks = blocks, .table = table[0..IM], .workers = n };
    var ids: [MAX_THREADS]std.Thread = undefined;
    for (0..n) |i| ids[i] = try std.Thread.spawn(.{}, work, .{ q, i });
    for (ids[0..n]) |t| t.join();
}

/// BENCH_CPU (benchmark harness) when it holds a positive number, else the available processors.
fn benchCpu() usize {
    if (c.getenv("BENCH_CPU")) |p| {
        const n = std.fmt.parseInt(usize, std.mem.span(p), 10) catch 0;
        if (n > 0) return n;
    }
    return std.Thread.getCpuCount() catch 1;
}

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: usize = if (args.len > 1) try std.fmt.parseInt(usize, args[1], 10) else 1000;
    const threads = benchCpu();
    try repeat(">ONE Homo sapiens alu\n", n * 2);
    const iub = try selectionTable("acgtBDHKMNRSVWY", &.{ 0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02 });
    var seed: u32 = 42;
    try random(">TWO IUB ambiguity codes\n", seed, n * 3, iub, threads);
    seed = jump(seed, n * 3);
    const homo = try selectionTable("acgt", &.{ 0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008 });
    try random(">THREE Homo sapiens frequency\n", seed, n * 5, homo, threads);
}
