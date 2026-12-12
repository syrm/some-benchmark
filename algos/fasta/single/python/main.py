# fasta, single-threaded, the plain algorithm of the single-thread table (see single/README.md): one
# linear congruential generator stepped once per nucleotide, the nucleotide chosen by a linear
# search in the cumulative probabilities, the lines of 60 written one by one to the buffered
# binary stdout.

import sys

IM = 139968
IA = 3877
IC = 29573
LINE = 60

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


def random_fasta(out, header, symbols, probabilities, count):
    cumulative = []
    total = 0.0
    for p in probabilities:
        total += p
        cumulative.append(total)
    out.write(header)
    k = len(symbols)
    line = bytearray(LINE + 1)
    while count > 0:
        n = min(count, LINE)
        for i in range(n):
            r = random_next()
            j = 0
            while j < k - 1 and r >= cumulative[j]:
                j += 1
            line[i] = symbols[j]
        line[n] = 10
        out.write(line[:n + 1])
        count -= n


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
