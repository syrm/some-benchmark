# regex-redux, single-threaded, the plain algorithm of the single-thread table (see
# single/README.md): the whole standard input read, the headers and newlines removed, the nine
# variants counted, then the five replacements applied one after the other, with the standard
# regular expressions of the language
# (re).

import re
import sys

VARIANTS = [
    "agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
    "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
    "agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct"]
IUB = [
    ("tHa[Nt]", "<4>"), ("aND|caN|Ha[DS]|WaS", "<3>"), ("a[NSt]|BY", "<2>"),
    ("<[^>]*>", "|"), ("\\|[^|][^|]*\\|", "-")]


def count(pattern, seq):
    return sum(1 for _ in re.finditer(pattern.encode(), seq))


def replace(pattern, replacement, seq):
    return re.sub(pattern.encode(), replacement.encode(), seq)


def task(i, seq):
    """Task 0: the five replacements, one after the other; task i (1 to 9): variant i - 1."""
    if i == 0:
        s = seq
        for pattern, replacement in IUB:
            s = replace(pattern, replacement, s)
        return len(s)
    return count(VARIANTS[i - 1], seq)


def main():
    data = sys.stdin.buffer.read()
    seq = replace(">.*\n|\n", "", data)
    results = [0] * 10
    for i in range(1, 10):
        results[i] = task(i, seq)
    results[0] = task(0, seq)
    out = ["%s %d\n" % (v, results[i + 1]) for i, v in enumerate(VARIANTS)]
    out.append("\n%d\n%d\n%d\n" % (len(data), len(seq), results[0]))
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
