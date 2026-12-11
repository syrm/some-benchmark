# reverse-complement, multithreaded, the plain algorithm of the multi-thread table (see
# multi/README.md): the single-thread algorithm, whose complement of each sequence is split into
# BENCH_CPU contiguous runs of output lines, one thread per run, created then joined for every
# sequence; reading, gathering and writing stay on the main thread.

import os
import sys
import threading

LINE = 60
COMP = list(range(256))
for f, t in zip(b"ACBDGHKMNSRUTWVYacbdghkmnsrutwvy", b"TGVHCDMKNSYAAWBRTGVHCDMKNSYAAWBR"):
    COMP[f] = t


def fill(seq, length, out, first, last):
    for l in range(first, last):
        end = min((l + 1) * LINE, length)
        for i in range(l * LINE, end):
            out[i + l] = COMP[seq[length - 1 - i]]
        out[end + l] = 10


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def flush(out, seq):
    lines = (len(seq) + LINE - 1) // LINE
    buffer = bytearray(len(seq) + lines)
    nt = threads()
    running = [threading.Thread(target=fill, args=(seq, len(seq), buffer, lines * t // nt, lines * (t + 1) // nt))
               for t in range(nt)]
    for t in running:
        t.start()
    for t in running:
        t.join()
    out.write(buffer)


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
