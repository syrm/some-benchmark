# jsonserialize, single-threaded, the plain algorithm of the single-thread table (see single/README.md),
# Nim version: std/json trees (JsonNode).
# 10 times, builds the document of n records (single/README.md) and writes
# it in compact form; prints the size and the CRC-32 (IEEE) of the last text.
import std/[json, os, strutils]

type Gen = object
  state: uint64

proc next(g: var Gen): uint64 =
  g.state = g.state * 6364136223846793005'u64 + 1442695040888963407'u64
  g.state shr 33

# JsonNode objects keep the insertion order of their members.
proc record(g: var Gen, i: uint64): JsonNode =
  result = newJObject()
  result["active"] = newJBool(g.next() mod 2 == 0)
  result["big"] = newJInt(int64(g.next() mod 1000000007'u64) * 1000)
  result["id"] = newJInt(int64(i))
  result["name"] = newJString("user-" & $(g.next() mod 1000000))
  var depth = newJObject()
  depth["value"] = newJInt(int64(i mod 1000))
  var nested = newJObject()
  nested["depth"] = depth
  result["nested"] = nested
  result["note"] = newJString(if i mod 16 == 0: "line\n\"quoted\"\\end" else: "note " & $i)
  var scores = newJArray()
  for k in 0 ..< 4:
    scores.add newJFloat(float64(2 * (g.next() mod 200000) + 1) / 4.0)
  result["scores"] = scores
  let count = g.next() mod 4
  var tags = newJArray()
  for k in 0'u64 ..< count:
    tags.add newJString("t" & $(g.next() mod 50))
  result["tags"] = tags

proc build(n: uint64): JsonNode =
  var g = Gen(state: 42)
  var records = newJArray()
  for i in 0'u64 ..< n:
    records.add g.record(i)
  result = newJObject()
  result["count"] = newJInt(int64(n))
  result["records"] = records

# The standard library has no CRC-32: the usual byte-wise table.
const CrcTable = block:
  var table: array[256, uint32]
  for k in 0 ..< 256:
    var c = uint32(k)
    for j in 0 ..< 8:
      c = if (c and 1) != 0: 0xEDB88320'u32 xor (c shr 1) else: c shr 1
    table[k] = c
  table

proc crc32(text: string): uint32 =
  var c = 0xFFFFFFFF'u32
  for ch in text:
    c = CrcTable[int((c xor uint32(ord(ch))) and 0xFF)] xor (c shr 8)
  c xor 0xFFFFFFFF'u32

proc main() =
  let n = if paramCount() > 0: uint64(parseBiggestUInt(paramStr(1))) else: 1000'u64
  var text = ""
  for round in 0 ..< 10:
    text = $build(n)
  echo "bytes=", text.len, " crc32=", crc32(text)

main()
