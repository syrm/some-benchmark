# k-nucleotide, multithreaded, the plain algorithm of the multi-thread table (see
# multi/README.md): the single-thread algorithm, whose count of each length k is split into
# BENCH_CPU contiguous runs of positions, one thread per run (created then joined for every k),
# each counting into its own hash table; the main thread then adds the tables together.
# (dict).

import os
import sys
import threading

CODE = {ord("A"): 0, ord("C"): 1, ord("G"): 2, ord("T"): 3}


def count(seq, k, first, last, table):
    for i in range(first, last):
        key = 0
        for j in range(k):
            key = key * 4 + CODE[seq[i + j]]
        table[key] = table.get(key, 0) + 1


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def table_of(seq, k):
    positions = max(len(seq) - k + 1, 0)
    nt = threads()
    tables = [{} for _ in range(nt)]
    running = [threading.Thread(target=count, args=(seq, k, positions * t // nt, positions * (t + 1) // nt, tables[t]))
               for t in range(nt)]
    for t in running:
        t.start()
    for t in running:
        t.join()
    table = tables[0]
    for other in tables[1:]:
        for key, n in other.items():
            table[key] = table.get(key, 0) + n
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
    out = []
    frequencies(out, seq, 1)
    frequencies(out, seq, 2)
    for motif in ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"]:
        occurrences(out, seq, motif)
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main()
