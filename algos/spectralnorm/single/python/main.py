# spectral-norm, single-threaded, the plain algorithm of the single-thread table (see single/README.md):
# A(i, j) computed and divided for each element, one scalar sum per row.

import math
import sys


def a(i, j):
    return 1.0 / ((i + j) * (i + j + 1) // 2 + i + 1)


def av(v, out):
    n = len(v)
    for i in range(n):
        s = 0.0
        for j in range(n):
            s += a(i, j) * v[j]
        out[i] = s


def atv(v, out):
    n = len(v)
    for i in range(n):
        s = 0.0
        for j in range(n):
            s += a(j, i) * v[j]
        out[i] = s


def atav(v, out, tmp):
    av(v, tmp)
    atv(tmp, out)


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 5500
    u = [1.0] * n
    v = [0.0] * n
    tmp = [0.0] * n
    for _ in range(10):
        atav(u, v, tmp)
        atav(v, u, tmp)
    vbv = 0.0
    vv = 0.0
    for i in range(n):
        vbv += u[i] * v[i]
        vv += v[i] * v[i]
    sys.stdout.write("%.9f\n" % math.sqrt(vbv / vv))


if __name__ == "__main__":
    main()
