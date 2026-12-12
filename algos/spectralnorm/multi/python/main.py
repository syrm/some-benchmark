# spectral-norm, multithreaded, the plain algorithm of the multi-thread table (see multi/README.md):
# the single-thread algorithm, each matrix-vector product split into BENCH_CPU blocks of
# contiguous rows, one threading.Thread per block, started then joined for every product. With
# the default CPython build (GIL), the threads do not run Python code at the same time.

import math
import os
import sys
import threading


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


def product(nt, v, out, transposed):
    n = len(v)
    running = [threading.Thread(target=rows, args=(v, out, n * t // nt, n * (t + 1) // nt, transposed))
               for t in range(nt)]
    for t in running:
        t.start()
    for t in running:
        t.join()


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 5500
    nt = threads()
    u = [1.0] * n
    v = [0.0] * n
    tmp = [0.0] * n
    for _ in range(10):
        product(nt, u, tmp, False)
        product(nt, tmp, v, True)
        product(nt, v, tmp, False)
        product(nt, tmp, u, True)
    vbv = 0.0
    vv = 0.0
    for i in range(n):
        vbv += u[i] * v[i]
        vv += v[i] * v[i]
    sys.stdout.write("%.9f\n" % math.sqrt(vbv / vv))


if __name__ == "__main__":
    main()
