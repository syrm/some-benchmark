# jsonserialize, optimized table (see algos/OPT.md): the single-thread algorithm (single/README.md),
# with the ten builds and writes (independent rounds) run by a multiprocessing.Pool of BENCH_CPU
# processes (the GIL does not hold them back); the text of the last round is checked; Python
# version: the json module (C accelerator) from dict/list trees. 10 times, builds the document of n
# records (single/README.md) and writes it in compact form; prints the size and the CRC-32 (IEEE) of
# the last text.
import json
import multiprocessing
import os
import zlib
import sys

MASK = (1 << 64) - 1


class Gen:
    def __init__(self):
        self.state = 42

    def next(self):
        self.state = (self.state * 6364136223846793005 + 1442695040888963407) & MASK
        return self.state >> 33

    def record(self, i):
        r = {}
        r["active"] = self.next() % 2 == 0
        r["big"] = (self.next() % 1000000007) * 1000
        r["id"] = i
        r["name"] = "user-" + str(self.next() % 1000000)
        r["nested"] = {"depth": {"value": i % 1000}}
        r["note"] = "line\n\"quoted\"\\end" if i % 16 == 0 else "note " + str(i)
        r["scores"] = [(2 * (self.next() % 200000) + 1) / 4.0 for _ in range(4)]
        count = self.next() % 4
        r["tags"] = ["t" + str(self.next() % 50) for _ in range(count)]
        return r


def build(n):
    g = Gen()
    records = [g.record(i) for i in range(n)]
    return {"count": n, "records": records}


def dumps(document):
    return json.dumps(document, separators=(",", ":"), ensure_ascii=False).encode()


def build_round(job):
    """One round: builds and writes the document; returns the text of the last round only."""
    n, r = job
    text = dumps(build(n))
    return text if r == 9 else None


def threads():
    try:
        t = int(os.environ.get("BENCH_CPU", ""))
        if t > 0:
            return t
    except ValueError:
        pass
    return os.cpu_count() or 1


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    with multiprocessing.Pool(threads()) as pool:
        texts = pool.map(build_round, [(n, r) for r in range(10)], chunksize=1)
    text = texts[9]
    print("bytes=%d crc32=%d" % (len(text), zlib.crc32(text)))


main()
