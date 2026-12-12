# spectral-norm, optimized table (see algos/OPT.md): the algorithm of the multi-thread table, each
# matrix-vector product split into BENCH_CPU blocks of contiguous rows, run by a
# multiprocessing.Pool of BENCH_CPU processes created once (the GIL does not hold them back).

import math
import multiprocessing
import os
import sys


def a(i, j):
    return 1.0 / ((i + j) * (i + j + 1) // 2 + i + 1)


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def rows(v, out, first, last, transposed):
    n = len(v)
    for i in range(first, last):
        s = 0.0
        for j in range(n):
            s += (a(j, i) if transposed else a(i, j)) * v[j]
        out[i] = s


def block(job):
    """The products of rows first .. last-1, computed by rows."""
    v, first, last, transposed = job
    out = [0.0] * len(v)
    rows(v, out, first, last, transposed)
    return out[first:last]


def product(pool, nt, v, out, transposed):
    n = len(v)
    parts = pool.map(block, [(v, n * t // nt, n * (t + 1) // nt, transposed) for t in range(nt)], chunksize=1)
    out[:] = [x for part in parts for x in part]


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 5500
    nt = threads()
    u = [1.0] * n
    v = [0.0] * n
    tmp = [0.0] * n
    with multiprocessing.Pool(nt) as pool:
        for _ in range(10):
            product(pool, nt, u, tmp, False)
            product(pool, nt, tmp, v, True)
            product(pool, nt, v, tmp, False)
            product(pool, nt, tmp, u, True)
    vbv = 0.0
    vv = 0.0
    for i in range(n):
        vbv += u[i] * v[i]
        vv += v[i] * v[i]
    sys.stdout.write("%.9f\n" % math.sqrt(vbv / vv))


if __name__ == "__main__":
    main()
