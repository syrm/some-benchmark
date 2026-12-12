"""Reference of examples/algos/zstd in Python 3.14: the same corpora and work as ZstdBench.tenor, with the standard module
compression.zstd (a binding of libzstd; 1.5.7 in the MSYS2 build). The compressor is reused, one frame per corpus
with its content size (pledged size) and checksum, like the Tenor and libzstd frames. compression.zstd has no
decompression into an existing buffer, and a ZstdDecompressor object reads a single frame: each decompression is
compression.zstd.decompress, which creates its context and allocates the result. Arguments: corpus size in MiB
(default 8), number of timed runs (default 10). Standard output: corpus checksums and round trip checks (identical to
the Tenor program); standard error: sizes, ratios and best throughputs (MB = 10^6 bytes).
Optimized table (see algos/OPT.md): the two corpora are generated first, in order (one generator),
then the four (corpus, level) round trips, each with contexts and buffers of its own, are run by
a multiprocessing.Pool of BENCH_CPU processes (the GIL does not hold them back); the lines are printed in the order of the single-thread program.
"""
import multiprocessing
import os
import sys
import time
from compression import zstd

MASK = (1 << 64) - 1
state = 0x9E3779B97F4A7C15


def next_random():
    """Next 31 random bits (64-bit LCG of Knuth's MMIX, high bits)."""
    global state
    state = (state * 6364136223846793005 + 1442695040888963407) & MASK
    return state >> 33


WORDS = ["the", "of", "and", "to", "in", "a", "is", "that", "for", "it", "as", "was", "with", "be", "by",
         "on", "not", "he", "this", "are", "or", "his", "from", "at", "which", "but", "have", "an", "had", "they", "you", "were",
         "their", "one", "all", "we", "can", "her", "has", "there", "been", "if", "more", "when", "will", "would", "who", "so", "no",
         "compression", "stream", "window", "literal", "sequence", "offset", "entropy", "table", "state", "decoder", "encoder",
         "frame", "block", "Huffman", "checksum"]


def text(size):
    """Text-like corpus: sentences of 4 to 19 skewed words, some numbers, lines of at most 72 columns."""
    out = bytearray(size)
    words = [w.encode() for w in WORDS]
    p = 0
    column = 0
    left = 0
    capital = True
    while p < size:
        if left == 0:
            left = 4 + next_random() % 16
            capital = True
        r = next_random()
        w = words[((r & 63) * ((r >> 6) & 63)) >> 6]
        if (r >> 12) % 16 == 0:
            # A number instead of a word.
            w = str((r >> 16) % 100000).encode()
        n = len(w)
        for i in range(n):
            if p >= size:
                break
            c = w[i]
            if i == 0 and capital and c >= 97:
                c -= 32
            out[p] = c
            p += 1
        capital = False
        column += n
        left -= 1
        if left == 0 and p < size:
            out[p] = 46
            p += 1
            column += 1
        if p < size:
            if column >= 72:
                out[p] = 10
                column = 0
            else:
                out[p] = 32
                column += 1
            p += 1
    return bytes(out)


TAGS = ["alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta", "iota", "kappa", "lambda",
        "mu", "nu", "xi", "omicron", "pi"]


def binary(size):
    """Binary-like corpus: 32-byte little-endian records (size rounded down to whole records, then zero bytes)."""
    out = bytearray(size)
    tags = [t.encode()[:8] for t in TAGS]
    t = 1700000000
    value = 1 << 31
    for i in range(size // 32):
        p = i * 32
        r = next_random()
        t = (t + r % 1000) & MASK
        value = (value + (r >> 10) % 201 - 100) & MASK
        out[p:p + 4] = (i & 0xFFFFFFFF).to_bytes(4, "little")
        out[p + 4:p + 8] = (t & 0xFFFFFFFF).to_bytes(4, "little")
        out[p + 8:p + 12] = (value & 0xFFFFFFFF).to_bytes(4, "little")
        out[p + 12:p + 14] = (((r >> 18) % 8) * 257).to_bytes(2, "little")
        out[p + 14:p + 16] = (1 << ((r >> 21) % 4)).to_bytes(2, "little")
        tag = tags[(r >> 23) % 16]
        out[p + 16:p + 16 + len(tag)] = tag
        if (r >> 27) % 2 == 0:
            out[p + 24:p + 28] = next_random().to_bytes(4, "little")
            out[p + 28:p + 32] = next_random().to_bytes(4, "little")
    return bytes(out)


def fnv(b):
    h = 0xCBF29CE484222325
    for x in b:
        h = ((h ^ x) * 0x100000001B3) & MASK
    return h


def run(name, data, level, runs):
    c = zstd.ZstdCompressor(options={zstd.CompressionParameter.compression_level: level,
                                     zstd.CompressionParameter.checksum_flag: 1})

    def compress():
        c.set_pledged_input_size(len(data))
        return c.compress(data, mode=zstd.ZstdCompressor.FLUSH_FRAME)

    z = compress()
    best_c = best_d = float("inf")
    for _ in range(runs):
        t0 = time.perf_counter_ns()
        z = compress()
        best_c = min(best_c, time.perf_counter_ns() - t0)
    if not z[4] & 4 or zstd.get_frame_info(z).decompressed_size != len(data):
        raise RuntimeError("frame without checksum or content size")
    back = zstd.decompress(z)
    for _ in range(runs):
        t0 = time.perf_counter_ns()
        back = zstd.decompress(z)
        best_d = min(best_d, time.perf_counter_ns() - t0)
    print(f"python {name} level {level}: {len(data)} -> {len(z)} bytes, ratio {len(data) / len(z):.3f}, "
          f"compress {len(data) * 1000 / best_c:.1f} MB/s, decompress {len(data) * 1000 / best_d:.1f} MB/s", file=sys.stderr)
    return back == data


NAMES = ("text", "binary")
CORPORA = None


def job(args):
    """Round trip j: corpus j // 2 (CORPORA, inherited by the processes of the pool), level 1 or 3."""
    j, runs = args
    return run(NAMES[j // 2], CORPORA[j // 2], 1 + 2 * (j % 2), runs)


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def main():
    mib = int(sys.argv[1]) if len(sys.argv) > 1 else 8
    runs = int(sys.argv[2]) if len(sys.argv) > 2 else 10
    size = mib * 1048576
    global CORPORA
    t = text(size)
    CORPORA = (t, binary(size))
    with multiprocessing.Pool(threads()) as pool:
        ok = pool.map(job, [(j, runs) for j in range(4)], chunksize=1)
    for i, data in enumerate(CORPORA):
        print(f"{NAMES[i]}: {len(data)} bytes, fnv {fnv(data):016x}")
        for l in range(2):
            print(f"  level {1 + 2 * l}: round trip {'ok' if ok[2 * i + l] else 'FAILED'}")


if __name__ == "__main__":
    main()
