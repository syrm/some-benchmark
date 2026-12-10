// Adapted from hanabi1224/Programming-Language-Benchmarks, bench/algorithm/fasta/1.zig
// (https://github.com/hanabi1224/Programming-Language-Benchmarks), MIT License:
// Copyright (c) 2021 hanabi1224. Permission is hereby granted, free of charge, to any person
// obtaining a copy of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights to use, copy,
// modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
// permit persons to whom the Software is furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in all copies or
// substantial portions of the Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
// KIND, EXPRESS OR IMPLIED.
//
// Adaptations for the Tenor comparison (each marked "Adaptation" below when not mechanical):
// ported to the I/O and argument API of Zig 0.17 (std.io and std.process.args were replaced by
// std.Io; see the compatibility block at the end), managed ArrayList.

// From https://github.com/tiehuis/zig-benchmarks-game/blob/master/src/fasta.zig

const std = @import("std");

const max_line_length = 60;

const im = 139968;
const ia = 3877;
const ic = 29573;
var seed: u32 = 42;
fn nextRandom(max: f64) f64 {
    seed = (seed * ia + ic) % im;
    return max * @as(f64, @floatFromInt(seed)) / @as(f64, @floatFromInt(im));
}

const AminoAcid = struct {
    l: u8,
    p: f64,
};

fn repeatAndWrap(out: anytype, comptime sequence: []const u8, count: usize) void {
    var padded_sequence: [sequence.len + max_line_length]u8 = undefined;
    for (&padded_sequence, 0..) |*e, i| {
        e.* = sequence[i % sequence.len];
    }

    var off: usize = 0;
    var idx: usize = 0;
    while (idx < count) {
        const rem = count - idx;
        const line_length = @min(@as(usize, max_line_length), rem);

        // Zig 0.17: write may be partial with std.Io.Writer, hence writeAll (here and below).
        out.writeAll(padded_sequence[off .. off + line_length]) catch unreachable;
        out.writeByte('\n') catch unreachable;

        off += line_length;
        if (off > sequence.len) {
            off -= sequence.len;
        }
        idx += line_length;
    }
}

fn generateAndWrap(out: anytype, comptime nucleotides: []const AminoAcid, count: usize) void {
    var cum_prob: f64 = 0;
    var cum_prob_total: [nucleotides.len]f64 = undefined;
    for (nucleotides, 0..) |n, i| {
        cum_prob += n.p;
        cum_prob_total[i] = cum_prob * im;
    }

    var line: [max_line_length + 1]u8 = undefined;
    line[max_line_length] = '\n';

    var idx: usize = 0;
    while (idx < count) {
        const rem = count - idx;
        const line_length = @min(@as(usize, max_line_length), rem);

        for (line[0..line_length]) |*col| {
            const r = nextRandom(im);

            var c: usize = 0;
            for (cum_prob_total) |n| {
                if (n <= r) {
                    c += 1;
                }
            }

            col.* = nucleotides[c].l;
        }

        line[line_length] = '\n';
        out.writeAll(line[0 .. line_length + 1]) catch unreachable;
        idx += line_length;
    }
}

var buffer: [256]u8 = undefined;
var fixed_allocator = std.heap.FixedBufferAllocator.init(buffer[0..]);
var allocator = &fixed_allocator.allocator;

fn originalMain() !void {
    // Buffered by the compatibility writer, flushed at the end of main.
    const stdout = compatStdout();
    const n = try get_n();
    const homo_sapiens_alu = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGGTC" ++
        "AGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCGGGCG" ++
        "TGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGGAGGCGG" ++
        "AGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";
    try stdout.writeAll(">ONE Homo sapiens alu\n");
    repeatAndWrap(stdout, homo_sapiens_alu, 2 * n);

    const iub_nucleotide_info = &[_]AminoAcid{
        AminoAcid{ .l = 'a', .p = 0.27 },
        AminoAcid{ .l = 'c', .p = 0.12 },
        AminoAcid{ .l = 'g', .p = 0.12 },
        AminoAcid{ .l = 't', .p = 0.27 },
        AminoAcid{ .l = 'B', .p = 0.02 },
        AminoAcid{ .l = 'D', .p = 0.02 },
        AminoAcid{ .l = 'H', .p = 0.02 },
        AminoAcid{ .l = 'K', .p = 0.02 },
        AminoAcid{ .l = 'M', .p = 0.02 },
        AminoAcid{ .l = 'N', .p = 0.02 },
        AminoAcid{ .l = 'R', .p = 0.02 },
        AminoAcid{ .l = 'S', .p = 0.02 },
        AminoAcid{ .l = 'V', .p = 0.02 },
        AminoAcid{ .l = 'W', .p = 0.02 },
        AminoAcid{ .l = 'Y', .p = 0.02 },
    };
    try stdout.writeAll(">TWO IUB ambiguity codes\n");
    generateAndWrap(stdout, iub_nucleotide_info, 3 * n);

    const homo_sapien_nucleotide_info = &[_]AminoAcid{
        AminoAcid{ .l = 'a', .p = 0.3029549426680 },
        AminoAcid{ .l = 'c', .p = 0.1979883004921 },
        AminoAcid{ .l = 'g', .p = 0.1975473066391 },
        AminoAcid{ .l = 't', .p = 0.3015094502008 },
    };
    try stdout.writeAll(">THREE Homo sapiens frequency\n");
    generateAndWrap(stdout, homo_sapien_nucleotide_info, 5 * n);
}

fn get_n() !usize {
    var arg_it = compatArgs();
    _ = arg_it.skip();
    const arg = arg_it.next() orelse return 10;
    return try std.fmt.parseInt(u64, arg, 10);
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
