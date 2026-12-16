# fannkuch-redux, opt table (SPEC.md §5.4, annex A.3): the single's algorithm and arrays (each
# permutation copied into perm and flipped element by element), with family 1 only, a dynamic split:
# the n! permutations, numbered in the single's counting order, are cut into 256 blocks of
# contiguous indices per thread, which T = BENCH_CPU threads (std/typedthreads) take one after the
# other from an atomic counter (std/atomics), so that a thread done early takes the blocks left.
# Each block rebuilds the generator state at its first index (factorial number system), as the
# multi does; the sign of a permutation's flips in the checksum follows its global index, and the
# integer sums make the output independent of the split.

import std/[atomics, cpuinfo, os, strutils, typedthreads]

type
  Totals = object
    checksum: int64
    maxFlips: int32
  Worker = object
    n: int
    total, blocks: int64
    next: ptr Atomic[int64]
    res: Totals

proc bloc(n: int; first, last: int64): Totals =
  ## bloc(first, last) of the annex (multi table): the permutations of indices first .. last-1.
  if first >= last: return
  var perm, perm1, count: array[16, int32]
  for i in 0 ..< n: perm1[i] = int32(i)
  var idx = first
  var f = 1'i64
  for i in 1 ..< n: f *= int64(i)
  for i in countdown(n - 1, 1):
    let d = int(idx div f)
    idx = idx mod f
    count[i] = int32(i + 1 - d)
    for _ in 1 .. d:
      let p0 = perm1[0]
      for j in 0 ..< i: perm1[j] = perm1[j + 1]
      perm1[i] = p0
    f = f div int64(i)
  var r = 1
  var p = first
  while true:
    for i in 0 ..< n: perm[i] = perm1[i]
    var flips = 0'i32
    var k = int(perm[0])
    while k != 0:
      for i in 0 ..< (k + 1) div 2:
        swap(perm[i], perm[k - i])
      inc flips
      k = int(perm[0])
    result.maxFlips = max(result.maxFlips, flips)
    result.checksum += (if p mod 2 == 0: int64(flips) else: -int64(flips))
    if p + 1 == last: return
    while true:
      let p0 = perm1[0]
      for i in 0 ..< r: perm1[i] = perm1[i + 1]
      perm1[r] = p0
      dec count[r]
      if count[r] > 0: break
      inc r
    while r != 1:
      count[r - 1] = int32(r)
      dec r
    inc p

proc work(w: ptr Worker) {.thread.} =
  while true:
    let b = w.next[].fetchAdd(1, moRelaxed)
    if b >= w.blocks: return
    let totals = bloc(w.n, w.total * b div w.blocks, w.total * (b + 1) div w.blocks)
    w.res.checksum += totals.checksum
    w.res.maxFlips = max(w.res.maxFlips, totals.maxFlips)

proc threadCount(): int =
  ## T of the annex: BENCH_CPU when it holds a positive integer, else the logical processors.
  try:
    result = parseInt(getEnv("BENCH_CPU"))
  except ValueError:
    result = 0
  if result <= 0: result = max(1, countProcessors())

proc main() =
  let n = if paramCount() > 0: parseInt(paramStr(1)) else: 11
  let nt = threadCount()
  var total = 1'i64
  for i in 2 .. n: total *= int64(i)
  # 256 blocks per thread: the threads end within one block (1/256 of a share) of each other, and
  # rebuilding the state at a block start costs only a few hundred moves.
  let blocks = 256 * int64(nt)
  var next: Atomic[int64]
  var workers = newSeq[Worker](nt)
  var running = newSeq[Thread[ptr Worker]](nt)
  for t in 0 ..< nt:
    workers[t] = Worker(n: n, total: total, blocks: blocks, next: addr next)
    createThread(running[t], work, addr workers[t])
  joinThreads(running)
  var checksum = 0'i64
  var maxFlips = 0'i32
  for w in workers:
    checksum += w.res.checksum
    maxFlips = max(maxFlips, w.res.maxFlips)
  stdout.write($checksum & "\nPfannkuchen(" & $n & ") = " & $maxFlips & "\n")

main()
