# k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
# tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time: the positions of every k cut into
# BENCH_CPU blocks, each counted into a dict of its own by a multiprocessing.Pool of BENCH_CPU
# processes (the GIL does not hold them back), all the blocks submitted longest k first; then for
# every k the block tables, sent back to the main process, are added into one complete table,
# whose lines are printed in order. Every k-mer coded on 2 bits per nucleotide in an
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


def frequencies(out, table, seq, k):
    entries = sorted(table.items(), key=lambda e: (-e[1], e[0]))
    total = len(seq) - k + 1
    for key, n in entries:
        text = "".join("ACGT"[(key >> (2 * (k - 1 - j))) & 3] for j in range(k))
        out.append("%s %.3f\n" % (text, 100.0 * n / total))
    out.append("\n")


def occurrences(out, table, motif):
    key = 0
    for c in motif.encode():
        key = key * 4 + CODE[c]
    out.append("%d\t%s\n" % (table.get(key, 0), motif))


MOTIFS = ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"]
SEQ = None


K_OF = [1, 2, 3, 4, 6, 12, 18]   # job j: frequencies(1), frequencies(2), then the five motifs
NT = 1


def block(i):
    """Block b of job j (i = (6 - j) * NT + b): the positions n*b/NT .. n*(b+1)/NT counted into a
    table of its own; returns (j, the table)."""
    j, b = 6 - i // NT, i % NT
    k = K_OF[j]
    n = max(len(SEQ) - k + 1, 0)
    table = {}
    count(SEQ, k, n * b // NT, n * (b + 1) // NT, table)
    return j, table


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
    global SEQ, NT
    SEQ = seq   # inherited by the processes of the pool (fork)
    NT = threads()
    tables = [{} for _ in range(7)]
    with multiprocessing.Pool(NT) as pool:
        for j, part in pool.imap_unordered(block, range(7 * NT), chunksize=1):
            table = tables[j]
            if not table:
                tables[j] = part
            else:
                for key, n in part.items():
                    table[key] = table.get(key, 0) + n
    out = []
    for j in range(7):
        if j < 2:
            frequencies(out, tables[j], seq, j + 1)
        else:
            occurrences(out, tables[j], MOTIFS[j - 2])
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
