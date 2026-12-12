# regex-redux, optimized table (see algos/OPT.md): the algorithm of the multi-thread table, whose
# ten tasks (task 0: the five replacements one after the other; tasks 1 to 9: the nine variant
# counts) are taken one by one, task 0 first, by a multiprocessing.Pool of BENCH_CPU processes (the
# GIL does not hold them back); reading and cleaning stay on the main thread. (re).


import multiprocessing
import os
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


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


SEQ = None


def run(i):
    return task(i, SEQ)


def main():
    data = sys.stdin.buffer.read()
    seq = replace(">.*\n|\n", "", data)
    global SEQ
    SEQ = seq   # inherited by the processes of the pool (fork)
    with multiprocessing.Pool(threads()) as pool:
        results = pool.map(run, range(10), chunksize=1)
    out = ["%s %d\n" % (v, results[i + 1]) for i, v in enumerate(VARIANTS)]
    out.append("\n%d\n%d\n%d\n" % (len(data), len(seq), results[0]))
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
