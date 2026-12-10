# The Computer Language Benchmarks Game
# https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
#
# k-nucleotide, Nim version of the C #1 program (by Jeremy Zerfas): sequence
# THREE is coded on two bits per nucleotide and each of the seven requested
# results is computed by its own task with its own hash table (std/tables
# CountTable with the same simple shift-xor hash).

import std/[algorithm, atomics, cpuinfo, hashes, os, strutils, tables]

type
  Kmer = distinct uint64

  Task = object
    oligo: string   # nucleotides to count; empty for a frequency table
    length: int

  Job = object
    dna: seq[byte]
    next: Atomic[int]
    outputs: array[7, string]

const
  # Indexed by the three low bits of 'A', 'C', 'G', 'T' (either case).
  Codes: array[8, byte] = [32'u8, 0, 32, 1, 3, 32, 32, 2]
  Letters = "ACGT"
  OutputCapacity = 4096
  # In output order; the workers take them from the last (longest) one.
  Tasks = [
    Task(length: 1),
    Task(length: 2),
    Task(oligo: "GGT", length: 3),
    Task(oligo: "GGTA", length: 4),
    Task(oligo: "GGTATT", length: 6),
    Task(oligo: "GGTATTTTAATT", length: 12),
    Task(oligo: "GGTATTTTAATTTATAGT", length: 18)]

proc `==`(a, b: Kmer): bool {.borrow.}

proc hash(k: Kmer): Hash {.inline.} =
  Hash(uint64(k) xor (uint64(k) shr 7))

template code(nucleotide: char): byte = Codes[ord(nucleotide) and 7]

proc countKmers(dna: seq[byte], length: int): CountTable[Kmer] =
  let mask = (1'u64 shl (2 * length)) - 1
  var key = 0'u64
  for i in 0 ..< length - 1:
    key = ((key shl 2) and mask) or uint64(dna[i])
  for i in length - 1 ..< dna.len:
    key = ((key shl 2) and mask) or uint64(dna[i])
    result.inc(Kmer(key))

proc addFrequencies(output: var string, dna: seq[byte], length: int) =
  var entries: seq[tuple[key: uint64, count: int]]
  for key, count in countKmers(dna, length):
    entries.add((uint64(key), count))
  # Decreasing count, then increasing key.
  entries.sort(proc (a, b: tuple[key: uint64, count: int]): int =
    result = cmp(b.count, a.count)
    if result == 0:
      result = cmp(a.key, b.key))
  let total = float32(dna.len - length + 1)
  var name = newString(length)
  for (key, count) in entries:
    var k = key
    for j in countdown(length - 1, 0):
      name[j] = Letters[int(k and 3)]
      k = k shr 2
    let percent = 100'f32 * float32(count) / total
    output.add(name)
    output.add(' ')
    output.add(formatFloat(float64(percent), ffDecimal, 3))
    output.add('\n')

proc addCount(output: var string, dna: seq[byte], oligo: string) =
  let counts = countKmers(dna, oligo.len)
  var key = 0'u64
  for c in oligo:
    key = (key shl 2) or uint64(code(c))
  output.addInt(counts.getOrDefault(Kmer(key)))
  output.add('\t')
  output.add(oligo)

proc worker(job: ptr Job) {.thread.} =
  while true:
    let index = Tasks.high - job.next.fetchAdd(1)
    if index < 0:
      break
    let task = Tasks[index]
    if task.oligo.len == 0:
      addFrequencies(job.outputs[index], job.dna, task.length)
    else:
      addCount(job.outputs[index], job.dna, task.oligo)

proc readThirdSequence(): seq[byte] =
  var line = newStringOfCap(256)
  while stdin.readLine(line):
    if line.startsWith(">THREE"):
      break
  result = newSeqOfCap[byte](1 shl 20)
  while stdin.readLine(line):
    if line.len > 0 and line[0] == '>':
      break
    let start = result.len
    result.setLen(start + line.len)
    for i, c in line:
      result[start + i] = code(c)

proc processorCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc main() =
  var job: Job
  job.dna = readThirdSequence()
  # Allocated here so that the results stay owned by the main thread.
  for output in job.outputs.mitems:
    output = newStringOfCap(OutputCapacity)
  var threads = newSeq[Thread[ptr Job]](min(processorCount(), Tasks.len))
  for t in threads.mitems:
    createThread(t, worker, addr job)
  joinThreads(threads)
  for output in job.outputs:
    stdout.write(output, "\n")

main()
