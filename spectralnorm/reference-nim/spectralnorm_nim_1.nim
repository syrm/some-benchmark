# Adapted from the Programming-Language-Benchmarks program
# bench/algorithm/spectral-norm/2.nim (the multithreaded variant):
#   https://github.com/hanabi1224/Programming-Language-Benchmarks/blob/main/bench/algorithm/spectral-norm/2.nim
# Licence: Revised BSD license (LICENSE file of that folder; Copyright (c) 2004-2008
# Brent Fulgham, 2005-2019 Isaac Gouy).
# The computation (evala, times_i, the power method) is the original one. Changes for
# this repository: this header; the deprecated `threadpool` with one task per row (its
# program crashes or hangs when built with Nim 2.4.2 and --mm:orc) is replaced by
# std/typedthreads: threads that live for the whole power method, each one owning a
# fixed range of rows, and meet at a barrier after each matrix-vector product. Their
# number is BENCH_CPU, else the number of processors.

import std/[cpuinfo, locks, math, os, strutils, strformat, typedthreads]

type
  FloatArray = ptr UncheckedArray[float64]

  Barrier = object
    lock: Lock
    cond: Cond
    parties, waiting, generation: int

  Shared = object
    n: int
    u, v, x: FloatArray
    barrier: Barrier

  Task = object
    shared: ptr Shared
    first, last: int ## rows owned by the thread

proc wait(b: var Barrier) =
  acquire(b.lock)
  let generation = b.generation
  inc b.waiting
  if b.waiting == b.parties:
    b.waiting = 0
    inc b.generation
    broadcast(b.cond)
  else:
    while generation == b.generation:
      wait(b.cond, b.lock)
  release(b.lock)

proc evala(i:int,j:int):auto =
  var sum = i + j
  float64(sum * (sum + 1) div 2 + i + 1)

proc times_i(v: FloatArray, u: FloatArray, i: int, n: int, reverse:bool) =
  var sum = 0.0
  for j in 0..<n:
    if reverse:
      sum += u[j] / evala(j, i)
    else:
      sum += u[j] / evala(i, j)
  v[i] = sum

proc times(task: Task, v: FloatArray, u: FloatArray, reverse:bool) =
  for i in task.first..<task.last:
    times_i(v, u, i, task.shared.n, reverse)
  wait(task.shared.barrier)

proc a_times_transp(task: Task, v: FloatArray, u: FloatArray) =
  times(task, task.shared.x, u, false)
  times(task, v, task.shared.x, true)

proc powerMethod(task: Task) {.thread.} =
  for _ in 0..<10:
    a_times_transp(task, task.shared.v, task.shared.u)
    a_times_transp(task, task.shared.u, task.shared.v)

proc threadCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc main() =
  var pCount = paramCount()
  var n = 100
  if pCount > 0:
    n = parseInt(paramStr(1))
  doAssert n > 0, "n must be positive"

  var u = newSeq[float64](n)
  var v = newSeq[float64](n)
  var x = newSeq[float64](n)
  for i in 0..<n:
    u[i] = 1.0
    v[i] = 1.0

  let count = min(threadCount(), n)
  var shared = Shared(n: n,
                      u: cast[FloatArray](addr u[0]),
                      v: cast[FloatArray](addr v[0]),
                      x: cast[FloatArray](addr x[0]))
  initLock(shared.barrier.lock)
  initCond(shared.barrier.cond)
  shared.barrier.parties = count

  proc task(t: int): Task =
    Task(shared: addr shared, first: n * t div count, last: n * (t + 1) div count)

  let own = task(0)
  var threads = newSeq[Thread[Task]](count - 1)
  for t in 1..<count:
    createThread(threads[t - 1], powerMethod, task(t))
  powerMethod(own)
  joinThreads(threads)
  deinitCond(shared.barrier.cond)
  deinitLock(shared.barrier.lock)

  var vbv = 0.0
  var vv = 0.0
  for i in 0..<n:
    vbv += v[i] * u[i]
    vv += pow(v[i], 2)
  let ans = sqrt(vbv / vv)
  echo fmt"{ans:.9f}"

main()
