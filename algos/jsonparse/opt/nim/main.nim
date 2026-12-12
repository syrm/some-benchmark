# jsonparse, optimized table (see algos/OPT.md): the single-thread algorithm (single/README.md),
# with the ten parses and walks (independent rounds) run by BENCH_CPU threads (std/typedthreads)
# taking rounds from an atomic counter; the totals of the last round are printed; Nim version:
# std/json trees (JsonNode). Builds the document of n records (single/README.md), writes it once,
# then parses the text 10 times into a tree and walks each tree; prints the size of the text and the
# totals of the last walk.
import std/[atomics, cpuinfo, json, os, strutils, typedthreads]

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

type Walk = object
  objects, arrays, strings, stringBytes, trues: uint64
  integers, quarters: int64

proc visit(w: var Walk, v: JsonNode) =
  case v.kind
  of JObject:
    inc w.objects
    for key, value in v.pairs:
      w.stringBytes += uint64(key.len)
      w.visit(value)
  of JArray:
    inc w.arrays
    for element in v.elems:
      w.visit(element)
  of JString:
    inc w.strings
    w.stringBytes += uint64(v.str.len)
  of JInt:
    w.integers += v.num
  of JFloat:
    w.quarters += int64(v.fnum * 4.0)
  of JBool:
    if v.bval:
      inc w.trues
  of JNull:
    discard

type Rounds = object
  text: ptr string
  next: ptr Atomic[int]
  last: ptr Walk

proc work(r: Rounds) {.thread.} =
  ## Takes rounds until none is left; keeps the walk of the last round.
  while true:
    let round = r.next[].fetchAdd(1, moRelaxed)
    if round >= 10: break
    let tree = parseJson(r.text[])
    var w: Walk
    w.visit(tree)
    if round == 9: r.last[] = w

proc threads(): int =
  result = try: parseInt(getEnv("BENCH_CPU")) except ValueError: 0
  if result <= 0: result = countProcessors()

proc main() =
  let n = if paramCount() > 0: uint64(parseBiggestUInt(paramStr(1))) else: 1000'u64
  let text = $build(n)
  var last: Walk
  var next: Atomic[int]
  next.store(0)
  var running = newSeq[Thread[Rounds]](threads())
  for t in 0 ..< running.len:
    createThread(running[t], work, Rounds(text: unsafeAddr text, next: addr next, last: addr last))
  joinThreads(running)
  echo "bytes=", text.len, " objects=", last.objects, " arrays=", last.arrays, " strings=", last.strings,
    " stringBytes=", last.stringBytes, " trues=", last.trues, " integers=", last.integers,
    " quarters=", last.quarters

main()
