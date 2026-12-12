# k-nucleotide, single-threaded, the plain algorithm of the single-thread table (see
# single/README.md): sequence THREE read from standard input; for each length k, every k-mer coded
# on 2 bits per nucleotide in a 64-bit key (a loop of k at every position) and counted in the
# standard hash table of the language
# (dict).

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
