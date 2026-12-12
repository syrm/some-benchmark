# bignums, single-threaded, the plain algorithm of the single-thread table (see single/README.md):
# 6000!, fib(100000), sqrt(2) and e to 1000 decimals on multiprecision integers (Newton and a
# fixed-point series), each converted to decimal text, the whole repeated r times, with the
# multiprecision integers of the language (int).

import sys

sys.set_int_max_str_digits(0)


def decimals(name, t):
    return "%s: %s.%s ... %s" % (name, t[0], t[1:11], t[-20:])


def factorial():
    f = 1
    for k in range(2, 6001):
        f *= k
    t = str(f)
    return "6000!: %d digits, sum %d" % (len(t), sum(ord(c) - 48 for c in t))


def fibonacci():
    a, b = 0, 1
    for _ in range(100000):
        a, b = b, a + b
    t = str(a)
    return "fib(100000): %d digits, last %s" % (len(t), t[-20:])


def sqrt2():
    s = 10 ** 2000 * 2
    x = 10 ** 999 * 14
    for _ in range(12):
        x = (x + s // x) // 2
    return decimals("sqrt(2)", str(x))


def euler():
    term = 10 ** 1010
    e = term
    for k in range(1, 460):
        term //= k
        e += term
    e //= 10 ** 10
    return decimals("e", str(e))


def main():
    r = int(sys.argv[1]) if len(sys.argv) > 1 else 1
    lines = []
    for _ in range(r):
        lines = [factorial(), fibonacci(), sqrt2(), euler()]
    sys.stdout.write("".join(l + "\n" for l in lines))


if __name__ == "__main__":
    main()
