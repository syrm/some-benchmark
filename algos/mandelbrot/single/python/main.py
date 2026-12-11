# mandelbrot, single-threaded, the plain algorithm of the single-thread table (see single/README.md):
# each pixel iterated on its own in scalar 64-bit floating point, at most 50 iterations with an
# escape test after each one, 8 pixels packed per byte, each row written to the buffered binary
# stdout.

import sys

ITERATIONS = 50


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 200
    row_bytes = (n + 7) // 8
    inv = 2.0 / n
    out = sys.stdout.buffer
    out.write(b"P4\n%d %d\n" % (n, n))
    for y in range(n):
        ci = y * inv - 1.0
        row = bytearray(row_bytes)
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
                row[x >> 3] |= 0x80 >> (x & 7)
        out.write(row)
    out.flush()


if __name__ == "__main__":
    main()
