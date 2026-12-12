# reverse-complement, single-threaded, the plain algorithm of the single-thread table (see
# single/README.md): the whole standard input read into memory, each sequence gathered without its
# newlines, then complemented one byte at a time through a 256-entry table, from the end, into an
# output buffer of lines of 60, written with one write.

import sys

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


def flush(out, seq):
    lines = (len(seq) + LINE - 1) // LINE
    buffer = bytearray(len(seq) + lines)
    fill(seq, len(seq), buffer, 0, lines)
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
