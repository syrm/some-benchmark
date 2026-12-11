// Same workload as examples/bignums/java/Calculations.java in Zig, with the big integers of the
// standard library (std.math.big.int.Managed); the few decimal operations of java.math used here
// (HALF_EVEN rounding to a precision) are built on them, as in the Nim version.
const std = @import("std");
const Big = std.math.big.int.Managed;

const precision = 1010;

var gpa: std.mem.Allocator = undefined;
/// powers.items[k] = 10^k, computed on demand; heap cells, so that a pointer survives a resize.
var powers: std.ArrayList(?*Big) = .empty;

fn big(value: u64) !Big {
    return Big.initSet(gpa, value);
}

fn pow10(k: usize) !*const Big {
    if (k >= powers.items.len) try powers.appendNTimes(gpa, null, k + 1 - powers.items.len);
    if (powers.items[k] == null) {
        const p = try gpa.create(Big);
        p.* = try big(10);
        try p.pow(p, @intCast(k));
        powers.items[k] = p;
    }
    return powers.items[k].?;
}

/// Number of decimal digits of a positive integer (sizeInBaseUpperBound may be too large).
fn digitCount(x: *const Big) !usize {
    var d = x.sizeInBaseUpperBound(10);
    while (d > 1 and x.orderAbs((try pow10(d - 1)).*) == .lt) d -= 1;
    return d;
}

/// Rounds a quotient of at most `precision` digits, given the discarded fraction remainder/divisor.
fn roundHalfEven(quotient: *Big, remainder: *const Big, divisor: *const Big, exponent: *i64) !void {
    var twice = try Big.init(gpa);
    defer twice.deinit();
    try twice.shiftLeft(remainder, 1);
    const order = twice.order(divisor.*);
    if (order == .gt or (order == .eq and quotient.isOdd())) {
        try quotient.addScalar(quotient, 1);
        if (quotient.order((try pow10(precision)).*) == .eq) {
            var q = try Big.init(gpa);
            var r = try Big.init(gpa);
            defer r.deinit();
            try q.divTrunc(&r, quotient, try pow10(1));
            quotient.swap(&q);
            q.deinit();
            exponent.* += 1;
        }
    }
}

/// Non-negative decimal: unscaled * 10^exponent.
const Decimal = struct {
    unscaled: Big,
    exponent: i64,

    fn of(unscaled: u64, exponent: i64) !Decimal {
        return .{ .unscaled = try big(unscaled), .exponent = exponent };
    }

    fn deinit(d: *Decimal) void {
        d.unscaled.deinit();
    }
};

/// Takes `unscaled` and rounds it to the precision.
fn rounded(unscaled: Big, exponent: i64) !Decimal {
    var value = unscaled;
    const digits = try digitCount(&value);
    if (digits <= precision) return .{ .unscaled = value, .exponent = exponent };
    const drop = digits - precision;
    defer value.deinit();
    var quotient = try Big.init(gpa);
    var remainder = try Big.init(gpa);
    defer remainder.deinit();
    const divisor = try pow10(drop);
    try quotient.divTrunc(&remainder, &value, divisor);
    var e = exponent + @as(i64, @intCast(drop));
    try roundHalfEven(&quotient, &remainder, divisor, &e);
    return .{ .unscaled = quotient, .exponent = e };
}

/// Exact sum rounded to the precision.
fn add(a: *const Decimal, b: *const Decimal) !Decimal {
    const hi, const lo = if (a.exponent >= b.exponent) .{ a, b } else .{ b, a };
    var sum = try Big.init(gpa);
    try sum.mul(&hi.unscaled, try pow10(@intCast(hi.exponent - lo.exponent)));
    try sum.add(&sum, &lo.unscaled);
    return rounded(sum, lo.exponent);
}

/// Quotient of positive values rounded to the precision.
fn divide(a: *const Decimal, b: *const Decimal) !Decimal {
    var shift: i64 = precision - (@as(i64, @intCast(try digitCount(&a.unscaled))) - @as(i64, @intCast(try digitCount(&b.unscaled))));
    var numerator = try Big.init(gpa);
    defer numerator.deinit();
    var divisor = try Big.init(gpa);
    defer divisor.deinit();
    var quotient = try Big.init(gpa);
    var remainder = try Big.init(gpa);
    defer remainder.deinit();
    while (true) {
        if (shift >= 0) {
            try numerator.mul(&a.unscaled, try pow10(@intCast(shift)));
            try divisor.copy(b.unscaled.toConst());
        } else {
            try numerator.copy(a.unscaled.toConst());
            try divisor.mul(&b.unscaled, try pow10(@intCast(-shift)));
        }
        try quotient.divTrunc(&remainder, &numerator, &divisor);
        const digits: i64 = @intCast(try digitCount(&quotient));
        if (digits == precision) break;
        shift += precision - digits;
    }
    var exponent = a.exponent - b.exponent - shift;
    try roundHalfEven(&quotient, &remainder, &divisor, &exponent);
    return .{ .unscaled = quotient, .exponent = exponent };
}

/// Plain notation with exactly `scale` decimals, truncated (setScale(scale, DOWN).toString()).
fn toScaleDown(x: *const Decimal, scale: usize) ![]u8 {
    var integer = try Big.init(gpa);
    defer integer.deinit();
    const shift = x.exponent + @as(i64, @intCast(scale));
    if (shift >= 0) {
        try integer.mul(&x.unscaled, try pow10(@intCast(shift)));
    } else {
        var r = try Big.init(gpa);
        defer r.deinit();
        try integer.divTrunc(&r, &x.unscaled, try pow10(@intCast(-shift)));
    }
    const digits = try integer.toString(gpa, 10, .lower);
    defer gpa.free(digits);
    const pad = if (digits.len <= scale) scale + 1 - digits.len else 0;
    const out = try gpa.alloc(u8, pad + digits.len + 1);
    @memset(out[0..pad], '0');
    const whole = pad + digits.len - scale;
    @memcpy(out[pad..whole], digits[0 .. digits.len - scale]);
    out[whole] = '.';
    @memcpy(out[whole + 1 ..], digits[digits.len - scale ..]);
    return out;
}

fn digitSum(t: []const u8) i64 {
    var s: i64 = 0;
    for (t) |c| s += c - '0';
    return s;
}

fn tail(t: []const u8, n: usize) []const u8 {
    return t[t.len - n ..];
}

var out_buffer: [1024]u8 = undefined;
var out_len: usize = 0;

fn print(comptime format: []const u8, args: anytype) !void {
    out_len += (try std.fmt.bufPrint(out_buffer[out_len..], format, args)).len;
}

pub fn main(init: std.process.Init) !void {
    gpa = init.gpa;

    var f = try big(1);
    var t = try Big.init(gpa);
    var k_big = try Big.init(gpa);
    for (2..6001) |k| {
        try k_big.set(k);
        try t.mul(&f, &k_big);
        f.swap(&t);
    }
    const ft = try f.toString(gpa, 10, .lower);
    try print("6000!: {d} digits, sum {d}\n", .{ ft.len, digitSum(ft) });

    var a = try big(0);
    var b = try big(1);
    for (0..100000) |_| {
        try a.add(&a, &b);
        a.swap(&b);
    }
    const fibt = try a.toString(gpa, 10, .lower);
    try print("fib(100000): {d} digits, last {s}\n", .{ fibt.len, tail(fibt, 20) });

    var two = try Decimal.of(2, 0);
    var x = try Decimal.of(14, -1);
    for (0..12) |_| {
        var q = try divide(&two, &x);
        var s = try add(&x, &q);
        q.deinit();
        const next = try divide(&s, &two);
        s.deinit();
        x.deinit();
        x = next;
    }
    const rt = try toScaleDown(&x, 1000);
    try print("sqrt(2): {s} ... {s}\n", .{ rt[0..12], tail(rt, 20) });

    var e = try Decimal.of(1, 0);
    var term = try Decimal.of(1, 0);
    for (1..460) |k| {
        var kd = try Decimal.of(k, 0);
        const next_term = try divide(&term, &kd);
        kd.deinit();
        term.deinit();
        term = next_term;
        const next_e = try add(&e, &term);
        e.deinit();
        e = next_e;
    }
    const et = try toScaleDown(&e, 1000);
    try print("e: {s} ... {s}\n", .{ et[0..12], tail(et, 20) });

    _ = std.c.write(1, &out_buffer, out_len);
}
