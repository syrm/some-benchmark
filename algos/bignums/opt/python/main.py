# bignums, optimized table (see algos/OPT.md): the single-thread algorithm, with the 4r computations
# (four per round, every round independent) run by a multiprocessing.Pool of BENCH_CPU processes
# (the GIL does not hold them back); the lines of the last round are printed. As in the
# single-thread table: 6000!, fib(100000), sqrt(2) and e to 1000 decimals on multiprecision integers
# (Newton and a fixed-point series), each converted to decimal text, the whole repeated r times,
# with the multiprecision integers of the language (int).

import multiprocessing
import os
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


JOBS = [factorial, fibonacci, sqrt2, euler]


def job(j):
    """Computation j: round j // 4, kind j % 4."""
    return JOBS[j % 4]()


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def main():
    r = int(sys.argv[1]) if len(sys.argv) > 1 else 1
    with multiprocessing.Pool(threads()) as pool:
        results = pool.map(job, range(4 * r), chunksize=1)
    lines = results[4 * (r - 1):]
    sys.stdout.write("".join(l + "\n" for l in lines))


if __name__ == "__main__":
    main()
