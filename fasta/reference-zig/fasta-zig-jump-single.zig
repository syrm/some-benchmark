// Benchmarks Game fasta, single thread: a port to Zig of the Tenor program examples/fasta/src, same
// algorithm (not a Benchmarks Game program): 12-lane LCG with the exact 12-step jump-ahead (5 steps
// of the 12 lanes per line of 60), a selection table (one load per nucleotide) and output buffers
// of 4096 lines. The multithreaded version is fasta-zig-jump.zig.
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
const BUFFER_LINES = 4096;
const REPEAT_TILES = 16;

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

var buffer: [BUFFER_LINES * (LINE + 1)]u8 = undefined;

/// count nucleotides drawn from table after generator state seed, in lines of 60; returns the
/// state after the last one.
fn random(header: []const u8, seed: u32, count: usize, table_slice: []const u8) u32 {
    writeAll(header);
    const table: *const [IM]u8 = table_slice[0..IM];
    for (0..BUFFER_LINES) |l| buffer[l * (LINE + 1) + LINE] = '\n';
    var s = seed;
    const full_lines = count / LINE;
    if (full_lines > 0) {
        var lanes: [12]u32 = undefined;
        lanes[11] = s;
        var j: usize = 11;
        while (j > 0) : (j -= 1) lanes[j - 1] = prevSeed(lanes[j]);
        var done: usize = 0;
        while (done < full_lines) {
            const batch: usize = @min(full_lines - done, BUFFER_LINES); // usize: @min would give u13
            for (0..batch) |l| {
                const line = buffer[l * (LINE + 1) ..][0..LINE];
                var g: usize = 0;
                while (g < LINE) : (g += 12) {
                    inline for (0..12) |k| {
                        lanes[k] = (lanes[k] * A12 + C12) % IM;
                        line[g + k] = table[lanes[k]];
                    }
                }
            }
            writeAll(buffer[0 .. batch * (LINE + 1)]);
            done += batch;
        }
        s = lanes[11];
    }
    const rem = count - full_lines * LINE;
    if (rem > 0) {
        for (0..rem) |i| {
            s = (s * IA + IC) % IM;
            buffer[i] = table[s];
        }
        buffer[rem] = '\n';
        writeAll(buffer[0 .. rem + 1]);
    }
    return s;
}

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const n: usize = if (args.len > 1) try std.fmt.parseInt(usize, args[1], 10) else 1000;
    try repeat(">ONE Homo sapiens alu\n", n * 2);
    const iub = try selectionTable("acgtBDHKMNRSVWY", &.{ 0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02 });
    const seed = random(">TWO IUB ambiguity codes\n", 42, n * 3, iub);
    const homo = try selectionTable("acgt", &.{ 0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008 });
    _ = random(">THREE Homo sapiens frequency\n", seed, n * 5, homo);
}
