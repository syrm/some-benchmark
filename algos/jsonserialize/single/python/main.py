# jsonserialize, single-threaded, the plain algorithm of the single-thread table (see single/README.md),
# Python version: the json module (C accelerator) from dict/list trees.
# 10 times, builds the document of n records (single/README.md) and writes
# it in compact form; prints the size and the CRC-32 (IEEE) of the last text.
import json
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


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    text = b""
    for _ in range(10):
        text = dumps(build(n))
    print("bytes=%d crc32=%d" % (len(text), zlib.crc32(text)))


main()
