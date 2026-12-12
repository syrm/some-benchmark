# jsonparse, single-threaded, the plain algorithm of the single-thread table (see single/README.md),
# Python version: the json module (C accelerator) into dict/list trees.
# Builds the document of n records (single/README.md), writes it once,
# then parses the text 10 times into a tree and walks each tree; prints the size of the text and
# the totals of the last walk.
import json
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


class Walk:
    def __init__(self):
        self.objects = self.arrays = self.strings = self.string_bytes = self.trues = 0
        self.integers = self.quarters = 0

    def visit(self, v):
        t = type(v)
        if t is dict:
            self.objects += 1
            for k, e in v.items():
                self.string_bytes += len(k)
                self.visit(e)
        elif t is list:
            self.arrays += 1
            for e in v:
                self.visit(e)
        elif t is str:
            self.strings += 1
            self.string_bytes += len(v)
        elif t is bool:
            if v:
                self.trues += 1
        elif t is int:
            self.integers += v
        elif t is float:
            self.quarters += int(v * 4.0)


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    text = dumps(build(n))
    last = Walk()
    for _ in range(10):
        w = Walk()
        w.visit(json.loads(text))
        last = w
    print("bytes=%d objects=%d arrays=%d strings=%d stringBytes=%d trues=%d integers=%d quarters=%d"
          % (len(text), last.objects, last.arrays, last.strings, last.string_bytes, last.trues, last.integers, last.quarters))


main()
