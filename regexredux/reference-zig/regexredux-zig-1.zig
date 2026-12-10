// The Computer Language Benchmarks Game regex-redux, in Zig for the Tenor comparison: no Zig program
// exists on the site nor in hanabi1224/Programming-Language-Benchmarks for this benchmark.
// Port of the C #5 program of the site (Jeremy Zerfas, Zoltan Herczeg; Revised BSD license), same
// algorithm with PCRE2 and its JIT: the descriptions and newlines are removed, then one thread
// makes the five replacements one after the other while one thread per pattern counts the nine
// patterns (the OpenMP sections and loop of the C program, with threads of their own).

const std = @import("std");

const Code = opaque {};
const MatchData = opaque {};
const MatchContext = opaque {};
const JitStack = opaque {};

const PCRE2_ZERO_TERMINATED: usize = ~@as(usize, 0);
const PCRE2_JIT_COMPLETE: u32 = 1;

extern fn pcre2_compile_8(pattern: [*:0]const u8, length: usize, options: u32, errorcode: *c_int, erroroffset: *usize, ccontext: ?*anyopaque) ?*Code;
extern fn pcre2_jit_compile_8(code: *Code, options: u32) c_int;
extern fn pcre2_jit_match_8(code: *Code, subject: [*]const u8, length: usize, startoffset: usize, options: u32, match_data: *MatchData, mcontext: ?*MatchContext) c_int;
extern fn pcre2_code_free_8(code: *Code) void;
extern fn pcre2_match_data_create_8(ovecsize: u32, gcontext: ?*anyopaque) ?*MatchData;
extern fn pcre2_match_data_free_8(match_data: *MatchData) void;
extern fn pcre2_get_ovector_pointer_8(match_data: *MatchData) [*]usize;
extern fn pcre2_match_context_create_8(gcontext: ?*anyopaque) ?*MatchContext;
extern fn pcre2_match_context_free_8(mcontext: *MatchContext) void;
extern fn pcre2_jit_stack_create_8(startsize: usize, maxsize: usize, gcontext: ?*anyopaque) ?*JitStack;
extern fn pcre2_jit_stack_free_8(stack: *JitStack) void;
extern fn pcre2_jit_stack_assign_8(mcontext: *MatchContext, callback: ?*anyopaque, callback_data: ?*anyopaque) void;

const allocator = std.heap.c_allocator;
const Bytes = std.array_list.Managed(u8);

/// Match context, JIT stack and match data of one thread.
const Matcher = struct {
    mcontext: *MatchContext,
    stack: *JitStack,
    mdata: *MatchData,

    fn init() Matcher {
        const mcontext = pcre2_match_context_create_8(null).?;
        const stack = pcre2_jit_stack_create_8(16384, 16384, null).?;
        // The C program passes the stack itself as callback data with a null callback.
        pcre2_jit_stack_assign_8(mcontext, null, stack);
        return .{ .mcontext = mcontext, .stack = stack, .mdata = pcre2_match_data_create_8(16, null).? };
    }

    fn deinit(self: Matcher) void {
        pcre2_match_context_free_8(self.mcontext);
        pcre2_jit_stack_free_8(self.stack);
        pcre2_match_data_free_8(self.mdata);
    }
};

fn compile(pattern: [*:0]const u8) *Code {
    var errorcode: c_int = 0;
    var erroroffset: usize = 0;
    const regex = pcre2_compile_8(pattern, PCRE2_ZERO_TERMINATED, 0, &errorcode, &erroroffset, null).?;
    _ = pcre2_jit_compile_8(regex, PCRE2_JIT_COMPLETE);
    return regex;
}

/// Search src for a pattern, replacing it with some specified replacement, and store the result in dst.
fn replace(pattern: [*:0]const u8, replacement: []const u8, src: []const u8, dst: *Bytes, m: Matcher) !void {
    const regex = compile(pattern);
    defer pcre2_code_free_8(regex);
    const match = pcre2_get_ovector_pointer_8(m.mdata);
    var pos: usize = 0;
    while (pcre2_jit_match_8(regex, src.ptr, src.len, pos, 0, m.mdata, m.mcontext) >= 0) {
        try dst.appendSlice(src[pos..match[0]]);
        try dst.appendSlice(replacement);
        pos = match[1];
    }
    try dst.appendSlice(src[pos..]);
}

const count_info = [_][:0]const u8{
    "agggtaaa|tttaccct",
    "[cgt]gggtaaa|tttaccc[acg]",
    "a[act]ggtaaa|tttacc[agt]t",
    "ag[act]gtaaa|tttac[agt]ct",
    "agg[act]taaa|ttta[agt]cct",
    "aggg[acg]aaa|ttt[cgt]ccct",
    "agggt[cgt]aa|tt[acg]accct",
    "agggta[cgt]a|t[acg]taccct",
    "agggtaa[cgt]|[acg]ttaccct",
};

const replace_info = [_]struct { [:0]const u8, []const u8 }{
    .{ "tHa[Nt]", "<4>" },
    .{ "aND|caN|Ha[DS]|WaS", "<3>" },
    .{ "a[NSt]|BY", "<2>" },
    .{ "<[^>]*>", "|" },
    .{ "\\|[^|][^|]*\\|", "-" },
};

/// All the replacements one after the other; the size of the result.
fn replaceAll(sequences: []const u8, result: *usize) void {
    const m = Matcher.init();
    defer m.deinit();
    var pre = Bytes.initCapacity(allocator, sequences.len) catch unreachable;
    var post = Bytes.initCapacity(allocator, sequences.len) catch unreachable;
    pre.appendSliceAssumeCapacity(sequences);
    for (replace_info) |r| {
        replace(r[0], r[1], pre.items, &post, m) catch unreachable;
        std.mem.swap(Bytes, &pre, &post);
        post.clearRetainingCapacity();
    }
    result.* = pre.items.len;
    pre.deinit();
    post.deinit();
}

/// Number of matches of one count pattern.
fn countMatches(pattern: [*:0]const u8, sequences: []const u8, result: *usize) void {
    const m = Matcher.init();
    defer m.deinit();
    const regex = compile(pattern);
    defer pcre2_code_free_8(regex);
    const match = pcre2_get_ovector_pointer_8(m.mdata);
    var count: usize = 0;
    var pos: usize = 0;
    while (pcre2_jit_match_8(regex, sequences.ptr, sequences.len, pos, 0, m.mdata, m.mcontext) >= 0) {
        count += 1;
        pos = match[1];
    }
    result.* = count;
}

const Work = struct {
    next: std.atomic.Value(usize) = std.atomic.Value(usize).init(0),
    sequences: []const u8,
    replaced_size: *usize,
    counts: *[count_info.len]usize,
};

/// Takes the tasks in order: 0 is the replacements, 1.. the counts.
fn worker(work: *Work) void {
    while (true) {
        const i = work.next.fetchAdd(1, .monotonic);
        if (i == 0) {
            replaceAll(work.sequences, work.replaced_size);
        } else if (i <= count_info.len) {
            countMatches(count_info[i - 1].ptr, work.sequences, &work.counts[i - 1]);
        } else return;
    }
}

/// BENCH_CPU (benchmark harness) when it holds a positive number, else 0.
fn benchEnvCpu() usize {
    const p = std.c.getenv("BENCH_CPU") orelse return 0;
    return std.fmt.parseInt(usize, std.mem.span(p), 10) catch 0;
}

pub fn main(init: std.process.Init) !void {
    var stdin_buffer: [1 << 16]u8 = undefined;
    var stdin_reader = std.Io.File.stdin().readerStreaming(init.io, &stdin_buffer);
    const input = try stdin_reader.interface.allocRemaining(allocator, .unlimited);

    // Find all sequence descriptions and new lines in input, replace them with empty strings, and
    // store the result in the sequences string.
    var sequences = try Bytes.initCapacity(allocator, input.len);
    {
        const m = Matcher.init();
        defer m.deinit();
        try replace(">.*\\n|\\n", "", input, &sequences, m);
    }

    var replaced_size: usize = 0;
    var counts: [count_info.len]usize = undefined;
    // The replacements and the counts are tasks taken in order by the threads: one per task, or
    // BENCH_CPU threads (benchmark harness) when it holds a positive number.
    var work = Work{ .sequences = sequences.items, .replaced_size = &replaced_size, .counts = &counts };
    const task_count = count_info.len + 1;
    const thread_count = blk: {
        const n = benchEnvCpu();
        break :blk if (n > 0 and n < task_count) n else task_count;
    };
    var threads: [task_count]std.Thread = undefined;
    for (threads[0..thread_count]) |*t| t.* = try std.Thread.spawn(.{}, worker, .{&work});
    for (threads[0..thread_count]) |t| t.join();

    var stdout_buffer: [4096]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writerStreaming(init.io, &stdout_buffer);
    const out = &stdout_writer.interface;
    for (count_info, counts) |pattern, count| try out.print("{s} {d}\n", .{ pattern, count });
    try out.print("\n{d}\n{d}\n{d}\n", .{ input.len, sequences.items.len, replaced_size });
    try out.flush();
}
