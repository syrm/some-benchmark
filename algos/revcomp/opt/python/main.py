# reverse-complement, optimized table (see algos/OPT.md): the algorithm of the multi-thread table,
# the single-thread algorithm, whose complement of each sequence is split into BENCH_CPU contiguous
# runs of output lines, run by a multiprocessing.Pool of BENCH_CPU processes for every sequence (the
# GIL does not hold them back; the sequence reaches them through fork, each returns its lines);
# reading, gathering and writing stay on the main thread.

import multiprocessing
import os
import sys

LINE = 60
COMP = list(range(256))
for f, t in zip(b"ACBDGHKMNSRUTWVYacbdghkmnsrutwvy", b"TGVHCDMKNSYAAWBRTGVHCDMKNSYAAWBR"):
    COMP[f] = t


SEQ = bytearray()   # the current sequence, inherited by the processes of the pool (fork)


def fill(first, last):
    seq, length = SEQ, len(SEQ)
    out = bytearray(min(last * LINE, length) - first * LINE + (last - first))
    base = first * LINE + first
    for l in range(first, last):
        end = min((l + 1) * LINE, length)
        for i in range(l * LINE, end):
            out[i + l - base] = COMP[seq[length - 1 - i]]
        out[end + l - base] = 10
    return out


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def flush(out, seq):
    global SEQ
    SEQ = seq
    lines = (len(seq) + LINE - 1) // LINE
    nt = threads()
    with multiprocessing.Pool(nt) as pool:
        parts = pool.starmap(fill, [(lines * t // nt, lines * (t + 1) // nt) for t in range(nt)], chunksize=1)
    for part in parts:
        out.write(part)


def main():
    data = sys.stdin.buffer.read()
    out = sys.stdout.buffer
    seq = bytearray()
    started = False
    pos = 0
    while pos < len(data):
        end = data.find(b"\n", pos)
        if end < 0:
            end = len(data)
        if data[pos] == 62:
            if started:
                flush(out, seq)
            started = True
            seq = bytearray()
            out.write(data[pos:end + 1])
        else:
            seq += data[pos:end]
        pos = end + 1
    if started:
        flush(out, seq)
    out.flush()


if __name__ == "__main__":
    main()
