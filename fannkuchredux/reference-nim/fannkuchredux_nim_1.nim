# The Computer Language Benchmarks Game, fannkuch-redux.
#
# Nim version of the C clang #6 program (by Ilya Kurdyukov, based on C++ g++ #6 by
# Andrei Simion): a permutation is one SSE register, flips and rotations are byte
# shuffles. The n! permutations are cut into blocks of consecutive indices that the
# worker threads take from an atomic counter.

import std/[atomics, bitops, cpuinfo, os, strutils, typedthreads]

type M128i {.importc: "__m128i", header: "immintrin.h", bycopy.} = object

{.push importc: "_$1", header: "immintrin.h", nodecl.}
proc mm_setzero_si128(): M128i
proc mm_set1_epi8(a: int8): M128i
proc mm_setr_epi8(a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p: int8): M128i
proc mm_add_epi8(a, b: M128i): M128i
proc mm_sub_epi8(a, b: M128i): M128i
proc mm_cmpeq_epi8(a, b: M128i): M128i
proc mm_cmpgt_epi8(a, b: M128i): M128i
proc mm_andnot_si128(a, b: M128i): M128i
proc mm_blendv_epi8(a, b, mask: M128i): M128i
proc mm_shuffle_epi8(a, b: M128i): M128i
proc mm_alignr_epi8(a, b: M128i, count: cint): M128i
proc mm_bsrli_si128(a: M128i, count: cint): M128i
proc mm_movemask_epi8(a: M128i): cint
proc mm_cvtsi128_si32(a: M128i): cint
{.pop.}

const
  MaxN = 16
  ManyBlocks = 720
  FewBlocks = 24

var
  masksShift: array[MaxN, M128i]
  factorials: array[MaxN + 1, int]

type
  Job = object
    n, blockSize, total: int
    nextStart: Atomic[int]

  Worker = object
    job: ptr Job
    checksum: int
    maxFlips: int

template ramp16(): M128i =
  mm_setr_epi8(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15)

proc initTables() =
  let
    ramp = ramp16()
    one = mm_set1_epi8(1)
    ramp1 = mm_bsrli_si128(ramp, 1)
  var
    old = ramp
    v0 = mm_sub_epi8(mm_setzero_si128(), ramp)
  factorials[0] = 1
  for i in 0 ..< MaxN:
    let v2 = mm_blendv_epi8(v0, ramp, v0)
    let v1 = mm_blendv_epi8(ramp1, v2, mm_sub_epi8(v0, one))
    old = mm_shuffle_epi8(old, v1)
    masksShift[i] = old
    factorials[i + 1] = factorials[i] * (i + 1)
    v0 = mm_add_epi8(v0, one)

proc fannkuch(worker: ptr Worker) {.thread.} =
  let
    job = worker.job
    n = job.n
    blockSize = job.blockSize
    total = job.total
    ramp = ramp16()
    zero = mm_setzero_si128()
    one = mm_set1_epi8(1)
  var
    checksum = 0
    maxFlips = 0

  while true:
    let blockStart = job.nextStart.fetchAdd(blockSize, moRelaxed)
    if blockStart >= total: break

    # Build the permutation and the counters of the first index of the block.
    var
      current = ramp
      countVec = zero
      mask = mm_sub_epi8(ramp, mm_set1_epi8(int8(n)))
      rest = blockStart
    for i in countdown(n - 1, 0):
      let d = rest div factorials[i]
      rest -= d * factorials[i]
      var v2 = mm_set1_epi8(int8(d))
      countVec = mm_alignr_epi8(countVec, v2, 15)
      let v1 = mm_add_epi8(ramp, v2)
      var v0 = mm_add_epi8(mask, v2) # ramp - i + d
      v0 = mm_blendv_epi8(v0, v1, v0)
      v2 = mm_shuffle_epi8(current, v0)
      current = mm_blendv_epi8(current, v2, mask)
      mask = mm_add_epi8(mask, one)

    # Handle one permutation and advance to the next one.
    template step(accumulate: untyped) =
      var
        perm = current
        first = mm_cvtsi128_si32(current)
      let
        overflow = mm_sub_epi8(countVec, ramp)
        i = countTrailingZeroBits(cast[uint32](mm_movemask_epi8(overflow)))
        index = mm_set1_epi8(int8(i))
        kept = mm_andnot_si128(mm_cmpgt_epi8(index, ramp), countVec)
      countVec = mm_sub_epi8(kept, mm_cmpeq_epi8(index, ramp))
      current = mm_shuffle_epi8(current, masksShift[i])
      if (first and 0xff) != 0:
        var
          flips = 0
          head = mm_shuffle_epi8(perm, zero)
        while true:
          var v0 = mm_sub_epi8(head, ramp)
          head = mm_shuffle_epi8(perm, head)
          v0 = mm_blendv_epi8(v0, ramp, v0)
          perm = mm_shuffle_epi8(perm, v0)
          first = mm_cvtsi128_si32(head)
          inc flips
          if (first and 0xff) == 0: break
        accumulate(checksum, flips)
        if flips > maxFlips: maxFlips = flips

    # Permutations are handled in pairs: even indices add, odd indices subtract.
    var left = blockSize
    while true:
      step(`+=`)
      if left == 1: break
      step(`-=`)
      left -= 2
      if left == 0: break

  worker.checksum = checksum
  worker.maxFlips = maxFlips

proc threadCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc blockCount(total: int): int =
  ## Blocks must have an even size (or be the only one).
  if total >= ManyBlocks * 64 and total mod (2 * ManyBlocks) == 0: ManyBlocks
  elif total mod (2 * FewBlocks) == 0: FewBlocks
  else: 1

proc main() =
  let n = if paramCount() > 0: parseInt(paramStr(1)) else: 7
  if n < 1 or n > MaxN:
    quit("n must be in 1..16")
  initTables()

  var job = Job(n: n, total: factorials[n])
  let blocks = blockCount(job.total)
  job.blockSize = job.total div blocks
  job.nextStart.store(0)

  let count = min(threadCount(), blocks)
  var
    workers = newSeq[Worker](count)
    threads = newSeq[Thread[ptr Worker]](count - 1)
  for w in workers.mitems:
    w.job = addr job
  for i in 0 ..< threads.len:
    createThread(threads[i], fannkuch, addr workers[i + 1])
  fannkuch(addr workers[0])
  joinThreads(threads)

  var checksum, maxFlips = 0
  for w in workers:
    checksum += w.checksum
    maxFlips = max(maxFlips, w.maxFlips)
  stdout.write(checksum, "\nPfannkuchen(", n, ") = ", maxFlips, "\n")

main()
