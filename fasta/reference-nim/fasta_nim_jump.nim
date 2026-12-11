# Benchmarks Game fasta, multithreaded without any sequential section: a port to Nim of the Rust
# program reference-rust/fasta-rust-jump (itself a port of the Tenor program src-threads-jump),
# same algorithm (not a Benchmarks Game program).
#
# The random sequences are cut into blocks of 16384 lines and each block computes the generator
# state at its start by an exact jump-ahead (the generator is an affine map modulo IM, so n steps
# are one affine map, composed by squaring). Inside a block: 12-lane LCG with the 12-step jump and
# a selection table (one load per nucleotide). Worker threads (BENCH_CPU, else the available
# processors) take the blocks in turn; only the output is ordered: a block is written after the
# previous one, and its writer wakes only the worker of the next block.

import std/[atomics, cpuinfo, locks, os, posix, strutils]

const
  IM = 139968'u32
  IA = 3877'u32
  IC = 29573'u32
  # Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^32 before the %).
  A12 = 2449'u32
  C12 = 133476'u32
  # Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
  INV_IA = 80941'u64
  Line = 60
  BlockLines = 16384
  Block = BlockLines * Line
  RepeatTiles = 16
  Alu = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" &
    "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" &
    "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" &
    "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" &
    "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" &
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" &
    "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA"

type Table = array[IM.int, uint8]

proc writeAll(p: pointer, len: int) =
  var done = 0
  while done < len:
    let w = posix.write(1, cast[pointer](cast[int](p) + done), len - done)
    if w <= 0: quit(1)
    done += w

proc writeAll(s: string) =
  if s.len > 0: writeAll(unsafeAddr s[0], s.len)

proc prevSeed(s: uint32): uint32 =
  ## Previous LCG state: inverse of s -> (s * IA + IC) % IM.
  uint32((s.uint64 + (IM - IC).uint64) * INV_IA mod IM.uint64)

proc jump(s: uint32, steps: uint64): uint32 =
  ## The generator state n steps after s: the affine map s -> (IA * s + IC) % IM applied n times.
  var (a, c, ba, bc, n) = (1'u64, 0'u64, IA.uint64, IC.uint64, steps)
  let m = IM.uint64
  while n > 0:
    if (n and 1) == 1:
      a = ba * a mod m
      c = (ba * c + bc) mod m
    bc = (ba * bc + bc) mod m
    ba = ba * ba mod m
    n = n shr 1
  uint32((a * s.uint64 + c) mod m)

proc selectionTable(symbols: string, probabilities: openArray[float]): ptr Table =
  ## Nucleotide selected for each generator output r: the first symbol whose cumulative
  ## probability exceeds r / IM (the last symbol if none does).
  result = cast[ptr Table](allocShared(sizeof(Table)))
  var sum = probabilities[0]
  var j = 0
  for i in 0 ..< IM.int:
    let r = i.float / IM.float
    while j + 1 < symbols.len and r >= sum:
      inc j
      sum += probabilities[j]
    result[i] = symbols[j].uint8

proc repeat(header: string, count: int) =
  ## The ALU sequence repeated over count nucleotides, in lines of 60.
  writeAll(header)
  let periodBytes = Alu.len * (Line + 1)
  var tiled = newStringOfCap(periodBytes * RepeatTiles)
  for line in 0 ..< Alu.len:
    for c in 0 ..< Line: tiled.add Alu[(line * Line + c) mod Alu.len]
    tiled.add '\n'
  for t in 1 ..< RepeatTiles: tiled.add tiled[0 ..< periodBytes]
  let periods = count div (Alu.len * Line)
  for i in 0 ..< periods div RepeatTiles: writeAll(tiled)
  if periods mod RepeatTiles > 0: writeAll(addr tiled[0], periods mod RepeatTiles * periodBytes)
  let rest = count - periods * Alu.len * Line
  if rest > 0: writeAll(addr tiled[0], rest + rest div Line)
  if rest mod Line != 0: writeAll("\n")

proc fillLines(buffer: ptr UncheckedArray[uint8], lines: int, s: uint32, table: ptr Table) =
  ## Fills lines of 60 nucleotides (each followed by its newline, already in place) that follow
  ## state s: 12 independent lanes, each advanced by the 12-step jump.
  var lanes: array[12, uint32]
  lanes[11] = s
  for j in countdown(10, 0): lanes[j] = prevSeed(lanes[j + 1])
  for l in 0 ..< lines:
    let line = l * (Line + 1)
    for g in countup(0, Line - 1, 12):
      for k in 0 ..< 12:
        lanes[k] = (lanes[k] * A12 + C12) mod IM
        buffer[line + g + k] = table[lanes[k]]

type
  Sequence = object
    ## One random sequence, shared by its workers.
    seed: uint32
    count, blocks, workers: int
    table: ptr Table
    next: Atomic[int]   # block whose turn it is to be written
    locks: seq[Lock]
    signals: seq[Cond]
  Worker = tuple[seq: ptr Sequence, first: int]

proc work(w: Worker) {.thread.} =
  let q = w.seq
  let first = w.first
  let buffer = cast[ptr UncheckedArray[uint8]](allocShared(BlockLines * (Line + 1)))
  for l in 0 ..< BlockLines: buffer[l * (Line + 1) + Line] = uint8('\n')
  var b = first
  while b < q.blocks:
    let start = b * Block
    let len = min(q.count - start, Block)
    let s = jump(q.seed, start.uint64)
    let lines = len div Line
    var bytes = lines * (Line + 1)
    fillLines(buffer, lines, s, q.table)
    let rem = len - lines * Line
    if rem > 0:
      # Last block only: the final partial line, one step at a time.
      var t = jump(s, uint64(lines * Line))
      for i in 0 ..< rem:
        t = (t * IA + IC) mod IM
        buffer[bytes + i] = q.table[t]
      buffer[bytes + rem] = uint8('\n')
      bytes += rem + 1
    acquire(q.locks[first])
    while q.next.load(moAcquire) != b: wait(q.signals[first], q.locks[first])
    release(q.locks[first])
    # Only the worker of block b gets here while next == b.
    writeAll(buffer, bytes)
    let after = (b + 1) mod q.workers
    acquire(q.locks[after])
    q.next.store(b + 1, moRelease)
    signal(q.signals[after])
    release(q.locks[after])
    b += q.workers
  deallocShared(buffer)

proc random(header: string, seed: uint32, count: int, table: ptr Table, threads: int) =
  ## Writes count nucleotides drawn from table, after generator state seed, with threads workers.
  writeAll(header)
  let blocks = (count + Block - 1) div Block
  let n = min(threads, blocks)
  if n == 0: return
  var q = Sequence(seed: seed, count: count, blocks: blocks, workers: n, table: table,
                   locks: newSeq[Lock](n), signals: newSeq[Cond](n))
  for i in 0 ..< n:
    initLock(q.locks[i])
    initCond(q.signals[i])
  var threadsSeq = newSeq[Thread[Worker]](n)
  for i in 0 ..< n: createThread(threadsSeq[i], work, (addr q, i))
  joinThreads(threadsSeq)

proc benchCpu(): int =
  ## BENCH_CPU (benchmark harness) when it holds a positive number, else the available processors.
  result = try: parseInt(getEnv("BENCH_CPU")) except ValueError: 0
  if result <= 0: result = countProcessors()
  if result <= 0: result = 1

let n = if paramCount() > 0: parseInt(paramStr(1)) else: 1000
let threads = benchCpu()
repeat(">ONE Homo sapiens alu\n", n * 2)
let iub = selectionTable("acgtBDHKMNRSVWY",
  [0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02])
var seed = 42'u32
random(">TWO IUB ambiguity codes\n", seed, n * 3, iub, threads)
seed = jump(seed, uint64(n * 3))
let homo = selectionTable("acgt", [0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008])
random(">THREE Homo sapiens frequency\n", seed, n * 5, homo, threads)
