# fannkuch-redux, multithreaded, the plain algorithm of the multi-thread table (see
# multi/README.md): the n! permutations, in the counting order of the single-thread program,
# split into BENCH_CPU contiguous blocks of indices, one threading.Thread per block; each thread
# rebuilds the generator state at the start of its block (factorial number system). With the
# default CPython build (GIL), the threads do not run Python code at the same time.

import math
import os
import sys
import threading


def block(n, first, last, results, slot):
    checksum = max_flips = 0
    if first < last:
        perm = [0] * 16
        perm1 = list(range(n)) + [0] * (16 - n)
        count = [0] * 16
        idx = first
        f = math.factorial(n - 1)
        for i in range(n - 1, 0, -1):
            d, idx = divmod(idx, f)
            count[i] = i + 1 - d
            for _ in range(d):
                p0 = perm1[0]
                for j in range(i):
                    perm1[j] = perm1[j + 1]
                perm1[i] = p0
            f //= i
        r = 1
        p = first
        while True:
            for i in range(n):
                perm[i] = perm1[i]
            flips = 0
            k = perm[0]
            while k != 0:
                for i in range((k + 1) >> 1):
                    perm[i], perm[k - i] = perm[k - i], perm[i]
                flips += 1
                k = perm[0]
            if flips > max_flips:
                max_flips = flips
            checksum += flips if p % 2 == 0 else -flips
            if p + 1 == last:
                break
            while True:
                p0 = perm1[0]
                for i in range(r):
                    perm1[i] = perm1[i + 1]
                perm1[r] = p0
                count[r] -= 1
                if count[r] > 0:
                    break
                r += 1
            while r != 1:
                count[r - 1] = r
                r -= 1
            p += 1
    results[slot] = (checksum, max_flips)


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 11
    nt = threads()
    total = math.factorial(n)
    results = [None] * nt
    running = [threading.Thread(target=block, args=(n, total * t // nt, total * (t + 1) // nt, results, t))
               for t in range(nt)]
    for t in running:
        t.start()
    for t in running:
        t.join()
    checksum = sum(c for c, _ in results)
    max_flips = max(m for _, m in results)
    sys.stdout.write("%d\nPfannkuchen(%d) = %d\n" % (checksum, n, max_flips))


if __name__ == "__main__":
    main()
