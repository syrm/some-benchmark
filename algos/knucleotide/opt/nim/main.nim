# k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
# tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time, one job each taken by BENCH_CPU threads
# (std/typedthreads) from an atomic counter, longest k first; each job writes its lines into its own
# string, printed in order at the end. Every k-mer coded on 2 bits per nucleotide in a 64-bit key
# and counted in a std/tables Table[uint64, int].

import std/[algorithm, atomics, cpuinfo, os, strutils, tables, typedthreads]

proc code(c: char): uint64 =
  case c
  of 'A': 0
  of 'C': 1
  of 'G': 2
  else: 3

proc count(seq: ptr UncheckedArray[char], k, first, last: int, table: var Table[uint64, int]) =
  for i in first ..< last:
    var key = 0'u64
    for j in 0 ..< k:
      key = key * 4 + code(seq[i + j])
    table.mgetOrPut(key, 0) += 1

proc tableOf(seq: string, k: int): Table[uint64, int] =
  result = initTable[uint64, int]()
  if seq.len >= k:
    count(cast[ptr UncheckedArray[char]](unsafeAddr seq[0]), k, 0, seq.len - k + 1, result)

proc frequencies(output: var string, seq: string, k: int) =
  var entries: seq[(uint64, int)]
  for key, n in tableOf(seq, k): entries.add((key, n))
  entries.sort(proc (a, b: (uint64, int)): int =
    if a[1] != b[1]: cmp(b[1], a[1]) else: cmp(a[0], b[0]))
  let total = float64(seq.len - k + 1)
  for (key, n) in entries:
    var text = newString(k)
    for j in 0 ..< k: text[j] = "ACGT"[int((key shr (2 * (k - 1 - j))) and 3)]
    output.add(text & " " & formatFloat(100.0 * float64(n) / total, ffDecimal, 3) & "\n")
  output.add("\n")

proc occurrences(output: var string, seq: string, motif: string) =
  let table = tableOf(seq, motif.len)
  var key = 0'u64
  for c in motif: key = key * 4 + code(c)
  output.add($table.getOrDefault(key, 0) & "\t" & motif & "\n")

const motifs = ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"]

type Jobs = object
  ## Job j: frequencies(1), frequencies(2), then the five motifs, each into its own text.
  sequence: ptr string
  texts: ptr array[7, string]
  next: ptr Atomic[int]

proc work(jobs: Jobs) {.thread.} =
  ## Takes jobs, longest k first, until none is left.
  while true:
    let i = jobs.next[].fetchAdd(1, moRelaxed)
    if i >= 7: break
    let j = 6 - i
    if j < 2: frequencies(jobs.texts[][j], jobs.sequence[], j + 1)
    else: occurrences(jobs.texts[][j], jobs.sequence[], motifs[j - 2])

proc threads(): int =
  result = try: parseInt(getEnv("BENCH_CPU")) except ValueError: 0
  if result <= 0: result = countProcessors()

let input = stdin.readAll()
var sequence = newStringOfCap(input.len)
var inside = false
for line in input.split('\n'):
  if line.len > 0 and line[0] == '>':
    if inside: break
    inside = line.startsWith(">THREE")
  elif inside:
    sequence.add(line.toUpperAscii())
var texts: array[7, string]
var next: Atomic[int]
next.store(0)
var running = newSeq[Thread[Jobs]](threads())
for t in 0 ..< running.len:
  createThread(running[t], work, Jobs(sequence: addr sequence, texts: addr texts, next: addr next))
joinThreads(running)
for text in texts: stdout.write(text)
