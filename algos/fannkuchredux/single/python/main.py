# fannkuch-redux, single-threaded, the plain algorithm of the single-thread table (see single/README.md):
# permutations in counting order of single/c/main.c, each one copied and flipped
# element by element; no vector, no shuffle table, no packed integer.

import sys


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 11
    perm = [0] * 16
    perm1 = [0] * 16
    count = [0] * 16
    max_flips = checksum = perm_count = 0
    r = n
    for i in range(n):
        perm1[i] = i
    while True:
        while r != 1:
            count[r - 1] = r
            r -= 1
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
        checksum += flips if perm_count % 2 == 0 else -flips
        while True:
            if r == n:
                sys.stdout.write("%d\nPfannkuchen(%d) = %d\n" % (checksum, n, max_flips))
                return
            p0 = perm1[0]
            for i in range(r):
                perm1[i] = perm1[i + 1]
            perm1[r] = p0
            count[r] -= 1
            if count[r] > 0:
                break
            r += 1
        perm_count += 1


if __name__ == "__main__":
    main()
