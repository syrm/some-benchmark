# pidigits, optimized table (see algos/OPT.md): the program of the single-thread table, since no
# feature of the optimized table applies to this sequential computation; as there (see
# single/README.md): the spigot of Gibbons (num, acc, den), one term per step and one digit test
# with two divisions, with the multiprecision integers of the language (int).

import sys


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 27
    out = []
    num, acc, den = 1, 0, 1
    line = [" "] * 10
    i = 0
    k = 0
    while i < n:
        k += 1
        k2 = 2 * k + 1
        acc = (acc + num * 2) * k2
        den *= k2
        num *= k
        if num > acc:
            continue
        d3 = (num * 3 + acc) // den
        d4 = (num * 4 + acc) // den
        if d3 != d4:
            continue
        line[i % 10] = chr(48 + d3)
        i += 1
        if i % 10 == 0:
            out.append("%s\t:%d\n" % ("".join(line), i))
        acc = (acc - den * d3) * 10
        num *= 10
    if i % 10 != 0:
        for j in range(i % 10, 10):
            line[j] = " "
        out.append("%s\t:%d\n" % ("".join(line), i))
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
