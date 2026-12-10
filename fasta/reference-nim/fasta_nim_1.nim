# fasta, Nim version.
#
# Adapted from bench/algorithm/fasta/2.nim of Programming-Language-Benchmarks
# (MIT License), by hanabi1224, jackhftang and contributors, itself based in
# parts on a Rust version by the Rust Project Developers and TeXitoi:
# https://github.com/hanabi1224/Programming-Language-Benchmarks/blob/main/bench/algorithm/fasta/2.nim
#
# Kept: the integer threshold tables, the generator and the selection rule.
# Changed for speed, following the C #3 and Rust #7 Benchmarks Game programs:
# the selection rule is tabulated once for all IM generator outputs; the
# repeated sequence is written one whole period at a time; the random
# sequences are produced by several threads that take turns advancing the
# serial generator for one block, translate it in parallel and write the
# blocks in order.

import std/[cpuinfo, locks, os, strutils]

const
  LineWidth = 60
  RandMod = 139968
  BlockLines = 1024
  BlockLen = LineWidth * BlockLines
  MaxThreads = 4
  Alu = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGGAGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA"

proc toOffsetTable[N](probs: array[N, (char, float64)]): array[N, (uint32, char)] =
  var offset = 0.0
  for it, (chr, prob) in probs:
    offset += prob
    result[it] = (uint32(offset * float64(RandMod)), chr)

const
  Iub = toOffsetTable({
    'a': 0.27,
    'c': 0.12,
    'g': 0.12,
    't': 0.27,
    'B': 0.02,
    'D': 0.02,
    'H': 0.02,
    'K': 0.02,
    'M': 0.02,
    'N': 0.02,
    'R': 0.02,
    'S': 0.02,
    'V': 0.02,
    'W': 0.02,
    'Y': 0.02
  })
  HomoSapiens = toOffsetTable({
    'a': 0.3029549426680,
    'c': 0.1979883004921,
    'g': 0.1975473066391,
    't': 0.3015094502008
  })

type Rand = object
  seed: uint32

proc gen(rand: var Rand): uint32 {.inline.} =
  rand.seed = (rand.seed * 3877 + 29573) mod RandMod
  result = rand.seed

proc select(table: openArray[(uint32, char)], val: uint32): char =
  result = table[^1][1]
  for it in 0 ..< table.len - 1:
    let (prob, chr) = table[it]
    if val <= prob:
      result = chr
      break

var
  # State shared by the worker threads of one random sequence.
  genLock, writeLock: Lock
  written: Cond
  selection: array[RandMod, char]
  rand = Rand(seed: 42)    # guarded by genLock
  remaining: int           # guarded by genLock
  nextBlock: int           # guarded by genLock
  writeTurn: int           # guarded by writeLock

proc write(buffer: string, len: int) =
  if len > 0 and stdout.writeChars(buffer, 0, len) != len:
    quit("write error", 1)

proc makeRepeatFasta(heading, source: string, n: int) =
  stdout.write(heading)
  # One period of the formatted output: source.len full lines.
  var period = newString(source.len * (LineWidth + 1))
  var offset = 0
  for line in 0 ..< source.len:
    for column in 0 ..< LineWidth:
      period[offset] = source[(line * LineWidth + column) mod source.len]
      inc offset
    period[offset] = '\n'
    inc offset
  for _ in 1 .. n div (source.len * LineWidth):
    write(period, period.len)
  let left = n mod (source.len * LineWidth)
  write(period, left + left div LineWidth)
  if n mod LineWidth != 0:
    stdout.write('\n')

proc randomWorker() {.thread.} =
  var
    numbers = newSeqUninit[uint32](BlockLen)
    buffer = newString(BlockLen + BlockLines)
  while true:
    # Generate the numbers of the next block (serial dependency).
    acquire(genLock)
    let count = min(BlockLen, remaining)
    if count == 0:
      release(genLock)
      break
    var local = rand
    for it in 0 ..< count:
      numbers[it] = local.gen()
    rand = local
    remaining -= count
    let id = nextBlock
    inc nextBlock
    release(genLock)

    # Translate into nucleotides, in parallel with the other threads.
    var
      offset = 0
      start = 0
    while start < count:
      let width = min(LineWidth, count - start)
      for it in 0 ..< width:
        buffer[offset + it] = selection[numbers[start + it]]
      offset += width
      buffer[offset] = '\n'
      inc offset
      start += width

    # Write the blocks in generation order.
    acquire(writeLock)
    while writeTurn != id:
      wait(written, writeLock)
    write(buffer, offset)
    inc writeTurn
    broadcast(written)
    release(writeLock)

proc makeRandFasta(heading: string, table: openArray[(uint32, char)],
                   n, threadCount: int) =
  stdout.write(heading)
  for val in 0 ..< RandMod:
    selection[val] = table.select(uint32(val))
  remaining = n
  nextBlock = 0
  writeTurn = 0
  var threads = newSeq[Thread[void]](threadCount)
  for t in threads.mitems:
    createThread(t, randomWorker)
  joinThreads(threads)

proc processorCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc main() =
  var n = 1
  if paramCount() > 0:
    n = parseInt(paramStr(1))
  let threadCount = min(processorCount(), MaxThreads)
  initLock(genLock)
  initLock(writeLock)
  initCond(written)
  makeRepeatFasta(">ONE Homo sapiens alu\n", Alu, n * 2)
  makeRandFasta(">TWO IUB ambiguity codes\n", Iub, n * 3, threadCount)
  makeRandFasta(">THREE Homo sapiens frequency\n", HomoSapiens, n * 5,
                threadCount)

when isMainModule:
  main()
