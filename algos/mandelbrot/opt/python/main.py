# mandelbrot, optimized table (see algos/OPT.md), the multi-thread algorithm: the single-thread
# algorithm on blocks of contiguous rows (64 per thread) taken dynamically by a multiprocessing.Pool
# of BENCH_CPU processes (the GIL does not hold them back), the image kept in memory and written
# once all the threads are joined. With the default CPython build (GIL), the threads do not run
# Python code at the same time.

import multiprocessing
import os
import sys

ITERATIONS = 50


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def rows(n, first, last, image):
    row_bytes = (n + 7) // 8
    inv = 2.0 / n
    for y in range(first, last):
        ci = y * inv - 1.0
        for x in range(n):
            cr = x * inv - 1.5
            zr = zi = tr = ti = 0.0
            i = 0
            while i < ITERATIONS and tr + ti <= 4.0:
                zi = 2.0 * zr * zi + ci
                zr = tr - ti + cr
                tr = zr * zr
                ti = zi * zi
                i += 1
            if tr + ti <= 4.0:
                image[y * row_bytes + (x >> 3)] |= 0x80 >> (x & 7)


def block_rows(job):
    """The bytes of rows first .. last-1, computed by rows in an image of their own."""
    n, first, last = job
    row_bytes = (n + 7) // 8
    image = bytearray(row_bytes * n)
    rows(n, first, last, image)
    return bytes(image[first * row_bytes:last * row_bytes])


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 200
    nt = threads()
    blocks = 64 * nt
    with multiprocessing.Pool(nt) as pool:
        parts = pool.map(block_rows, [(n, n * b // blocks, n * (b + 1) // blocks) for b in range(blocks)], chunksize=1)
    image = b"".join(parts)
    out = sys.stdout.buffer
    out.write(b"P4\n%d %d\n" % (n, n))
    out.write(image)
    out.flush()


if __name__ == "__main__":
    main()
