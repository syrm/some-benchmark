# regex-redux, multithreaded, the plain algorithm of the multi-thread table (see
# multi/README.md): the single-thread algorithm, whose ten tasks (task 0: the five replacements one
# after the other; tasks 1 to 9: the nine variant counts) are split into BENCH_CPU contiguous runs,
# one thread per run, created then joined once; reading and cleaning stay on the main thread.
# (re).


import os
import re
import sys
import threading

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


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def run(seq, results, first, last):
    for i in range(first, last):
        results[i] = task(i, seq)


def main():
    data = sys.stdin.buffer.read()
    seq = replace(">.*\n|\n", "", data)
    results = [0] * 10
    nt = threads()
    running = [threading.Thread(target=run, args=(seq, results, 10 * t // nt, 10 * (t + 1) // nt)) for t in range(nt)]
    for t in running:
        t.start()
    for t in running:
        t.join()
    out = ["%s %d\n" % (v, results[i + 1]) for i, v in enumerate(VARIANTS)]
    out.append("\n%d\n%d\n%d\n" % (len(data), len(seq), results[0]))
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
