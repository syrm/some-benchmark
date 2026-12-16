# spectral-norm, opt table (SPEC.md §5.4, annex A.13): the single's algorithm (A(i, j) divided for
# each element, one scalar sum per row in the order j = 0 … n-1) and its vectors u, v, tmp, with
# family 1: the T = BENCH_CPU threads (std/typedthreads) are created once instead of once per
# product. Each keeps the multi's block of contiguous rows [n*t/T, n*(t+1)/T) for the 40 products and
# waits for the other threads at a barrier (a std/locks lock and condition variable; the standard
# library has no barrier) before the next product. Family 4: A(i, j) is inlined on request
# ({.inline.}). The threads reach the vectors through pointers to their seqs (ORC's shared heap), so
# indexing keeps its bounds checks. The dot products and the output are computed on the main thread
# as in the single, so the result does not depend on T.

import std/[cpuinfo, locks, math, os, strutils, typedthreads]

type
  Barrier = object
    lock: Lock
    cond: Cond
    arrived: int # threads at the barrier in the current phase
    phase: int   # phases completed
  Job = object
    n, nt, first, last: int
    u, v, tmp: ptr seq[float64]
    barrier: ptr Barrier

proc a(i, j: int): float64 {.inline.} =
  1.0 / float64((i + j) * (i + j + 1) div 2 + i + 1)

# Returns once all nt threads have called it in the current phase.
proc arriveAndWait(b: ptr Barrier, nt: int) =
  acquire(b.lock)
  let phase = b.phase
  inc b.arrived
  if b.arrived == nt:
    b.arrived = 0
    inc b.phase
    broadcast(b.cond)
  else:
    while b.phase == phase:
      wait(b.cond, b.lock)
  release(b.lock)

# Rows first ..< last of A·v (Aᵗ·v if transposed).
proc rows(job: Job, v, output: ptr seq[float64], transposed: bool) =
  for i in job.first ..< job.last:
    var s = 0.0
    for j in 0 ..< job.n:
      s += (if transposed: a(j, i) else: a(i, j)) * v[][j]
    output[][i] = s

# One round: tmp = A·u, v = Aᵗ·tmp, tmp = A·v, u = Aᵗ·tmp, each product finished by every thread
# before the next starts.
proc worker(job: Job) {.thread.} =
  for _ in 0 ..< 10:
    rows(job, job.u, job.tmp, false)
    arriveAndWait(job.barrier, job.nt)
    rows(job, job.tmp, job.v, true)
    arriveAndWait(job.barrier, job.nt)
    rows(job, job.v, job.tmp, false)
    arriveAndWait(job.barrier, job.nt)
    rows(job, job.tmp, job.u, true)
    arriveAndWait(job.barrier, job.nt)

# T: BENCH_CPU when it holds a positive integer, else the number of logical processors.
proc threadCount(): int =
  try:
    result = parseInt(getEnv("BENCH_CPU"))
  except ValueError:
    result = 0
  if result <= 0:
    result = max(countProcessors(), 1)

let n = if paramCount() > 0: parseInt(paramStr(1)) else: 5500
let nt = threadCount()
var u = newSeq[float64](n)
var v = newSeq[float64](n)
var tmp = newSeq[float64](n)
for x in u.mitems: x = 1.0
var barrier: Barrier
initLock(barrier.lock)
initCond(barrier.cond)
var running = newSeq[Thread[Job]](nt)
for t in 0 ..< nt:
  createThread(running[t], worker, Job(n: n, nt: nt, first: n * t div nt, last: n * (t + 1) div nt,
    u: addr u, v: addr v, tmp: addr tmp, barrier: addr barrier))
joinThreads(running)
var vbv = 0.0
var vv = 0.0
for i in 0 ..< n:
  vbv += u[i] * v[i]
  vv += v[i] * v[i]
echo formatFloat(sqrt(vbv / vv), ffDecimal, 9) # snprintf("%#.*f"): exact rounding, SPEC.md §4.7
