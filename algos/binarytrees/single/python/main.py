# binary-trees, single-threaded, the plain algorithm of the single-thread table (see single/README.md):
# each node an object of the default CPython memory management (reference counting), each tree
# released as soon as it is checked; no pool and no arena.

import sys


class Node:
    def __init__(self):
        self.left = None
        self.right = None


# The node is allocated before its children (left, then right), in the order of the C program.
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


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 21
    min_depth = 4
    max_depth = max(min_depth + 2, n)
    stretch = max_depth + 1
    out = ["stretch tree of depth %d\t check: %d\n" % (stretch, check(bottom_up(stretch)))]
    long_lived = bottom_up(max_depth)
    for d in range(min_depth, max_depth + 1, 2):
        iterations = 1 << (max_depth - d + min_depth)
        c = 0
        for _ in range(iterations):
            c += check(bottom_up(d))
        out.append("%d\t trees of depth %d\t check: %d\n" % (iterations, d, c))
    out.append("long lived tree of depth %d\t check: %d\n" % (max_depth, check(long_lived)))
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
