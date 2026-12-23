# k-nucleotide, opt table (SPEC.md, section 5.4 and annex A.7): the algorithm and the hash table of
# the single table, with three families of section 5.4.
# - Family 1, standard threads with a free split: min(BENCH_CPU, 7) threads (std/typedthreads) take
#   the 7 tables (the frequencies of k = 1 and 2, then the 5 motifs) one by one from an atomic
#   counter (std/atomics), the largest k first, each counting a whole table and writing its lines
#   into its own string; the strings are printed in order at the end. Cutting each table into
#   blocks counted apart then merged, as the multi table does, cost more memory × time: the blocks
#   of the large k each hold most of the keys (JOURNAL.md, opt table).
# - Family 2: k is a static parameter of the counting loop, so that the compiler specializes the
#   loop of k of each table.
# - Family 8, early release: each table is freed as soon as its lines are written, instead of
#   living until the 7 tables are printed.
# The sequence THREE is read from standard input, each letter converted once to a code 0-3; the
# key of every k-mer is recomputed at each position by a loop of k (key * 4 + code, 64 bits). The
# hash table is the one the annex imposes, written here: open addressing, uint64 keys and uint32
# counts in two seqs, capacity 1024 at first, multiplicative hash, linear probing, doubled when
# more than half full.
# Not verified: written without a Nim toolchain.

import std/[algorithm, atomics, cpuinfo, os, strutils, typedthreads]

type Table = object
  ## A slot is empty when its count is 0: every key held has been counted at least once.
  keys: seq[uint64]
  counts: seq[uint32]
  bits, size: int

proc initTable(bits: int): Table =
  Table(keys: newSeq[uint64](1 shl bits), counts: newSeq[uint32](1 shl bits), bits: bits)

proc slot(t: Table, key: uint64): int =
  int((key * 0x9E3779B97F4A7C15'u64) shr (64 - t.bits))

proc add(t: var Table, key: uint64, n: uint32) =
  let mask = t.counts.len - 1
  var i = t.slot(key)
  while t.counts[i] != 0:
    if t.keys[i] == key:
      t.counts[i] += n
      return
    i = (i + 1) and mask
  t.keys[i] = key
  t.counts[i] = n
  inc t.size
  if t.size * 2 > mask + 1:  # more than half full: double, reinsert every entry in slot order
    let old = move t
    t = initTable(old.bits + 1)
    for j in 0 ..< old.counts.len:
      if old.counts[j] != 0: t.add(old.keys[j], old.counts[j])

proc get(t: Table, key: uint64): uint32 =
  let mask = t.counts.len - 1
  var i = t.slot(key)
  while t.counts[i] != 0:
    if t.keys[i] == key: return t.counts[i]
    i = (i + 1) and mask

proc code(c: char): uint8 =
  case c
  of 'A', 'a': result = 0
  of 'C', 'c': result = 1
  of 'G', 'g': result = 2
  of 'T', 't': result = 3
  else: raise newException(ValueError, "not a nucleotide: " & c)

proc countK(dna: openArray[uint8], k: static int, first, last: int, table: var Table) =
  for i in first ..< last:
    var key = 0'u64
    for j in 0 ..< k:
      key = key * 4 + uint64(dna[i + j])
    table.add(key, 1)

proc count(dna: openArray[uint8], k, first, last: int, table: var Table) =
  case k
  of 1: countK(dna, 1, first, last, table)
  of 2: countK(dna, 2, first, last, table)
  of 3: countK(dna, 3, first, last, table)
  of 4: countK(dna, 4, first, last, table)
  of 6: countK(dna, 6, first, last, table)
  of 12: countK(dna, 12, first, last, table)
  of 18: countK(dna, 18, first, last, table)
  else: raiseAssert "no table of length " & $k

proc byCount(a, b: (uint64, uint32)): int =
  ## By count, decreasing, then by key, increasing (the alphabetical order of the k-mers).
  if a[1] != b[1]: cmp(b[1], a[1]) else: cmp(a[0], b[0])

proc frequencies(dest: var string, table: Table, seqLen, k: int) =
  var entries: seq[(uint64, uint32)]
  for j in 0 ..< table.counts.len:
    if table.counts[j] != 0: entries.add((table.keys[j], table.counts[j]))
  entries.sort(byCount)
  let total = float64(seqLen - k + 1)
  for e in entries:
    var text = newString(k)
    for j in 0 ..< k: text[j] = "ACGT"[int((e[0] shr (2 * (k - 1 - j))) and 3)]
    dest.add(text); dest.add(' '); dest.add(formatFloat(100.0 * float64(e[1]) / total, ffDecimal, 3)); dest.add('\n')
  dest.add('\n')

proc occurrences(dest: var string, table: Table, motif: string) =
  var key = 0'u64
  for c in motif: key = key * 4 + uint64(code(c))
  dest.add($table.get(key)); dest.add('\t'); dest.add(motif); dest.add('\t'); dest.add($table.size); dest.add('\n')

const
  motifs = ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"]
  taskK = [1, 2, 3, 4, 6, 12, 18]  # the 7 tables in output order, with their length k

type Shared = object
  dna: seq[uint8]
  next: Atomic[int]  # the next table to count, in the order: largest k first
  texts: array[7, string]  # the lines of each table, in output order

proc worker(s: ptr Shared) {.thread.} =
  # Whole tables, the largest k first: no block to merge, and only one table per thread alive at a
  # time (JOURNAL.md, knucleotide opt).
  while true:
    let n = s.next.fetchAdd(1, moRelaxed)
    if n >= 7: break
    let task = 6 - n
    let k = taskK[task]
    var table = initTable(10)
    count(s.dna, k, 0, max(s.dna.len - k + 1, 0), table)
    var text = ""
    if task < 2: frequencies(text, table, s.dna.len, k)
    else: occurrences(text, table, motifs[task - 2])
    s.texts[task] = move text
    reset(table)  # family 8: the table, freed once its lines are written

proc threadCount(): int =
  ## BENCH_CPU when it holds a positive number, else the number of logical processors.
  try:
    result = parseInt(getEnv("BENCH_CPU"))
  except ValueError:
    result = 0
  if result <= 0:
    result = max(countProcessors(), 1)

proc readSequence(): seq[uint8] =
  ## The lines after the one that starts with ">THREE", up to the next '>' line, as codes 0-3.
  let input = stdin.readAll()
  result = newSeqOfCap[uint8](input.len)
  var inside = false
  var pos = 0
  while pos < input.len:
    var eol = input.find('\n', pos)
    if eol < 0: eol = input.len
    if input[pos] == '>':
      if inside: break
      inside = input.continuesWith(">THREE", pos)
    elif inside:
      for i in pos ..< eol: result.add(code(input[i]))
    pos = eol + 1

proc main() =
  var shared: Shared
  let nt = min(threadCount(), 7)
  shared.dna = readSequence()
  var workers = newSeq[Thread[ptr Shared]](nt)
  for t in 0 ..< nt: createThread(workers[t], worker, addr shared)
  joinThreads(workers)
  for text in shared.texts: stdout.write(text)

main()
