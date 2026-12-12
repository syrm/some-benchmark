# mandelbrot, multithreaded, the plain algorithm of the multi-thread table (see multi/README.md):
# the single-thread algorithm on BENCH_CPU blocks of contiguous rows, one threading.Thread per
# block, the image kept in memory and written once all the threads are joined. With the default
# CPython build (GIL), the threads do not run Python code at the same time.

import os
import sys
import threading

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


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 200
    nt = threads()
    image = bytearray((n + 7) // 8 * n)
    running = [threading.Thread(target=rows, args=(n, n * t // nt, n * (t + 1) // nt, image)) for t in range(nt)]
    for t in running:
        t.start()
    for t in running:
        t.join()
    out = sys.stdout.buffer
    out.write(b"P4\n%d %d\n" % (n, n))
    out.write(image)
    out.flush()


if __name__ == "__main__":
    main()
