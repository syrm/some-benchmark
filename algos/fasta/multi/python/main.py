# fasta, multithreaded, the plain algorithm of the multi-thread table (see multi/README.md): the
# single-thread algorithm by blocks of 1024 lines; for each block the main thread steps the linear
# congruential generator once per nucleotide, BENCH_CPU threads (contiguous runs of lines, created
# then joined for every block) choose the nucleotides by the linear search of the single program,
# then the main thread writes the block.

import os
import sys
import threading

IM = 139968
IA = 3877
IC = 29573
LINE = 60
BLOCK_LINES = 1024

ALU = (b"GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG"
       b"GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA"
       b"CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT"
       b"ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA"
       b"GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG"
       b"AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC"
       b"AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA")

seed = 42


def random_next():
    global seed
    seed = (seed * IA + IC) % IM
    return seed / IM


def repeat(out, header, count):
    out.write(header)
    line = bytearray(LINE + 1)
    pos = 0
    while count > 0:
        n = min(count, LINE)
        for i in range(n):
            line[i] = ALU[pos]
            pos = 0 if pos + 1 == len(ALU) else pos + 1
        line[n] = 10
        out.write(line[:n + 1])
        count -= n


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def lines(r, block, cumulative, symbols, m, first, last):
    k = len(symbols)
    for l in range(first, last):
        start = l * LINE
        n = min(m - start, LINE)
        at = l * (LINE + 1)
        for i in range(n):
            x = r[start + i]
            j = 0
            while j < k - 1 and x >= cumulative[j]:
                j += 1
            block[at + i] = symbols[j]
        block[at + n] = 10


def random_fasta(out, header, symbols, probabilities, count):
    cumulative = []
    total = 0.0
    for p in probabilities:
        total += p
        cumulative.append(total)
    out.write(header)
    nt = threads()
    r = [0.0] * (BLOCK_LINES * LINE)
    block = bytearray(BLOCK_LINES * (LINE + 1))
    while count > 0:
        m = min(count, BLOCK_LINES * LINE)
        nl = (m + LINE - 1) // LINE
        for i in range(m):
            r[i] = random_next()
        running = [threading.Thread(target=lines, args=(r, block, cumulative, symbols, m, nl * t // nt, nl * (t + 1) // nt))
                   for t in range(nt)]
        for t in running:
            t.start()
        for t in running:
            t.join()
        out.write(block[:m + nl])
        count -= m


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    out = sys.stdout.buffer
    repeat(out, b">ONE Homo sapiens alu\n", n * 2)
    random_fasta(out, b">TWO IUB ambiguity codes\n", b"acgtBDHKMNRSVWY",
                 [0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02], n * 3)
    random_fasta(out, b">THREE Homo sapiens frequency\n", b"acgt",
                 [0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008], n * 5)
    out.flush()


if __name__ == "__main__":
    main()
