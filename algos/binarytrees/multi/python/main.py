# binary-trees, multithreaded, the plain algorithm of the multi-thread table (see multi/README.md):
# the single-thread algorithm, the trees of each depth shared between BENCH_CPU threading.Threads
# (contiguous blocks) for every depth. With the default CPython build (GIL), the threads do not
# run Python code at the same time.

import os
import sys
import threading


class Node:
    def __init__(self):
        self.left = None
        self.right = None


def bottom_up(depth):
    n = Node()
    if depth > 0:
        n.left = bottom_up(depth - 1)
        n.right = bottom_up(depth - 1)
    return n


def check(n):
    if n.left is None:
        return 1
    return 1 + check(n.left) + check(n.right)


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def trees(depth, count, checks, slot):
    c = 0
    for _ in range(count):
        c += check(bottom_up(depth))
    checks[slot] = c


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 21
    nt = threads()
    min_depth = 4
    max_depth = max(min_depth + 2, n)
    stretch = max_depth + 1
    out = ["stretch tree of depth %d\t check: %d\n" % (stretch, check(bottom_up(stretch)))]
    long_lived = bottom_up(max_depth)
    for d in range(min_depth, max_depth + 1, 2):
        iterations = 1 << (max_depth - d + min_depth)
        checks = [0] * nt
        running = [threading.Thread(target=trees, args=(d, iterations * (t + 1) // nt - iterations * t // nt, checks, t))
                   for t in range(nt)]
        for t in running:
            t.start()
        for t in running:
            t.join()
        out.append("%d\t trees of depth %d\t check: %d\n" % (iterations, d, sum(checks)))
    out.append("long lived tree of depth %d\t check: %d\n" % (max_depth, check(long_lived)))
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
