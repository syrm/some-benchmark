// fasta, optimized table (see algos/OPT.md): the single-thread algorithm, one linear congruential
// generator stepped once per nucleotide, with the linear search of the single program in the
// cumulative probabilities done at compile time (comptime) for each of the 139968 values of the
// generator: a lookup table per alphabet, indexed by the generator state. The compatibility block
// at the end ports the I/O and arguments to the std.Io API of Zig 0.17.

const std = @import("std");

const IM: u32 = 139968;
const IA: u32 = 3877;
const IC: u32 = 29573;
const LINE = 60;

const ALU = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" ++
    "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" ++
    "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" ++
    "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" ++
    "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" ++
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" ++
    "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

/// The nucleotide of every generator state s, chosen as the single program does with
/// r = s / IM: the first symbol whose cumulative probability exceeds r (the last one otherwise).
/// Since r grows with s, each symbol covers one range of states: the search walks s once and
/// records where each range starts; the table is the concatenation of the ranges (writing the
/// states one by one is very slow at compile time in Zig 0.17).
fn lookup(comptime symbols: []const u8, comptime probabilities: [symbols.len]f64) [IM]u8 {
    @setEvalBranchQuota(10_000_000);
    const k = symbols.len;
    var cumulative: [k]f64 = undefined;
    var sum: f64 = 0;
    for (probabilities, 0..) |p, i| {
        sum += p;
        cumulative[i] = sum;
    }
    var bounds: [k + 1]u32 = undefined;
    bounds[0] = 0;
    var s: u32 = 0;
    var j: usize = 0;
    while (s < IM) : (s += 1) {
        const r = @as(f64, @floatFromInt(s)) / @as(f64, @floatFromInt(IM));
        while (j < k - 1 and r >= cumulative[j]) {
            j += 1;
            bounds[j] = s;
        }
    }
    while (j < k) {
        j += 1;
        bounds[j] = IM;
    }
    var table: []const u8 = "";
    for (symbols, 0..) |c, i| {
        const run: [bounds[i + 1] - bounds[i]]u8 = @splat(c);
        table = table ++ run;
    }
    return table[0..IM].*;
}

const iub = lookup("acgtBDHKMNRSVWY", .{ 0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02 });
const homo = lookup("acgt", .{ 0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008 });

var seed: u32 = 42;

fn repeat(out: *std.Io.Writer, header: []const u8, count_in: usize) !void {
    try out.writeAll(header);
    var line: [LINE + 1]u8 = undefined;
    var pos: usize = 0;
    var count = count_in;
    while (count > 0) {
        const n = @min(count, LINE);
        for (line[0..n]) |*c| {
            c.* = ALU[pos];
            pos = if (pos + 1 == ALU.len) 0 else pos + 1;
        }
        line[n] = '\n';
        try out.writeAll(line[0 .. n + 1]);
        count -= n;
    }
}

fn random(out: *std.Io.Writer, header: []const u8, table: *const [IM]u8, count_in: usize) !void {
    try out.writeAll(header);
    var line: [LINE + 1]u8 = undefined;
    var count = count_in;
    while (count > 0) {
        const n = @min(count, LINE);
        for (line[0..n]) |*c| {
            seed = (seed * IA + IC) % IM;
            c.* = table[seed];
        }
        line[n] = '\n';
        try out.writeAll(line[0 .. n + 1]);
        count -= n;
    }
}

fn originalMain() !void {
    const out = compatStdout();
    var arg_it = compatArgs();
    _ = arg_it.skip();
    const n: usize = if (arg_it.next()) |a| try std.fmt.parseInt(usize, a, 10) else 1000;
    try repeat(out, ">ONE Homo sapiens alu\n", n * 2);
    try random(out, ">TWO IUB ambiguity codes\n", &iub, n * 3);
    try random(out, ">THREE Homo sapiens frequency\n", &homo, n * 5);
}

// ---- Adaptation: Zig 0.17 compatibility (std.Io replaces std.io and std.process.args) ----
var compat_io: std.Io = undefined;
var compat_args: []const [:0]const u8 = &.{};
var compat_stdout_buffer: [1 << 16]u8 = undefined;
var compat_stdout_writer: std.Io.File.Writer = undefined;

const CompatArgs = struct {
    i: usize = 0,
    fn skip(self: *CompatArgs) bool {
        if (self.i >= compat_args.len) return false;
        self.i += 1;
        return true;
    }
    fn next(self: *CompatArgs) ?[:0]const u8 {
        if (self.i >= compat_args.len) return null;
        self.i += 1;
        return compat_args[self.i - 1];
    }
};

fn compatArgs() CompatArgs {
    return .{};
}

fn compatStdout() *std.Io.Writer {
    return &compat_stdout_writer.interface;
}

pub fn main(init: std.process.Init) !void {
    compat_io = init.io;
    compat_args = try init.minimal.args.toSlice(init.arena.allocator());
    compat_stdout_writer = std.Io.File.stdout().writerStreaming(init.io, &compat_stdout_buffer);
    try originalMain();
    try compat_stdout_writer.interface.flush();
}
