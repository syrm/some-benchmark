# binary-trees, optimized table (see algos/OPT.md): the single-thread algorithm, with the trees of
# every depth cut into chunks run by a multiprocessing.Pool of BENCH_CPU processes (dynamic
# chunks), so that the work runs in parallel despite the GIL. Python has no arena: each node
# stays a Python object, made compact by __slots__ (memory layout of the optimized table).

import multiprocessing
import os
import sys


class Node:
    __slots__ = ("left", "right")   # compact node: two slots, no per-object dictionary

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


def trees(job):
    k, depth, count = job
    c = 0
    for _ in range(count):
        c += check(bottom_up(depth))
    return k, c


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 21
    nt = threads()
    min_depth = 4
    max_depth = max(min_depth + 2, n)
    stretch = max_depth + 1
    out = ["stretch tree of depth %d\t check: %d\n" % (stretch, check(bottom_up(stretch)))]
    long_lived = bottom_up(max_depth)
    depths = list(range(min_depth, max_depth + 1, 2))
    jobs = []
    for k, d in enumerate(depths):
        it = 1 << (max_depth - d + min_depth)
        cs = max(1, it // (8 * nt))
        jobs += [(k, d, min(cs, it - done)) for done in range(0, it, cs)]
    checks = [0] * len(depths)
    with multiprocessing.Pool(nt) as pool:
        for k, c in pool.imap_unordered(trees, jobs):
            checks[k] += c
    for k, d in enumerate(depths):
        out.append("%d\t trees of depth %d\t check: %d\n" % (1 << (max_depth - d + min_depth), d, checks[k]))
    out.append("long lived tree of depth %d\t check: %d\n" % (max_depth, check(long_lived)))
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
