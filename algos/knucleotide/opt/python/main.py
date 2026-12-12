# k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
# tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time, one task each on a multiprocessing.Pool
# of BENCH_CPU processes (the GIL does not hold them back), submitted longest k first; each task
# returns its lines, printed in order at the end. Every k-mer coded on 2 bits per nucleotide in an
# integer key and counted in a dict.

import multiprocessing
import os
import sys

CODE = {ord("A"): 0, ord("C"): 1, ord("G"): 2, ord("T"): 3}


def count(seq, k, first, last, table):
    for i in range(first, last):
        key = 0
        for j in range(k):
            key = key * 4 + CODE[seq[i + j]]
        table[key] = table.get(key, 0) + 1


def table_of(seq, k):
    table = {}
    if len(seq) >= k:
        count(seq, k, 0, len(seq) - k + 1, table)
    return table


def frequencies(out, seq, k):
    entries = sorted(table_of(seq, k).items(), key=lambda e: (-e[1], e[0]))
    total = len(seq) - k + 1
    for key, n in entries:
        text = "".join("ACGT"[(key >> (2 * (k - 1 - j))) & 3] for j in range(k))
        out.append("%s %.3f\n" % (text, 100.0 * n / total))
    out.append("\n")


def occurrences(out, seq, motif):
    table = table_of(seq, len(motif))
    key = 0
    for c in motif.encode():
        key = key * 4 + CODE[c]
    out.append("%d\t%s\n" % (table.get(key, 0), motif))


MOTIFS = ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"]
SEQ = None


def job(j):
    """Job j: frequencies(1), frequencies(2), then the five motifs; returns (j, its lines)."""
    out = []
    if j < 2:
        frequencies(out, SEQ, j + 1)
    else:
        occurrences(out, SEQ, MOTIFS[j - 2])
    return j, "".join(out)


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def main():
    seq = bytearray()
    inside = False
    for line in sys.stdin.buffer.read().split(b"\n"):
        if line[:1] == b">":
            if inside:
                break
            inside = line.startswith(b">THREE")
        elif inside:
            seq += line.upper()
    global SEQ
    SEQ = seq   # inherited by the processes of the pool (fork)
    with multiprocessing.Pool(threads()) as pool:
        texts = dict(pool.imap_unordered(job, range(6, -1, -1), chunksize=1))
    sys.stdout.write("".join(texts[j] for j in range(7)))


if __name__ == "__main__":
    main()
