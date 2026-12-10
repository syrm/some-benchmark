# The Computer Language Benchmarks Game, spectral-norm.
#
# Nim version of the C clang #6 program (contributed by Miles): AVX 4x4 kernel with a
# single-precision reciprocal estimate refined in double precision. The worker threads
# live for the whole computation, each one owning a fixed range of rows (static
# schedule), and meet at a barrier after each matrix-vector product.

import std/[cpuinfo, locks, os, strutils, typedthreads]

type
  M128 {.importc: "__m128", header: "immintrin.h", bycopy.} = object
  M128d {.importc: "__m128d", header: "immintrin.h", bycopy.} = object
  M128i {.importc: "__m128i", header: "immintrin.h", bycopy.} = object
  M256d {.importc: "__m256d", header: "immintrin.h", bycopy.} = object

{.push importc: "_$1", header: "immintrin.h", nodecl.}
proc mm_set1_epi32(a: int32): M128i
proc mm_setr_epi32(a, b, c, d: int32): M128i
proc mm_add_epi32(a, b: M128i): M128i
proc mm_mullo_epi32(a, b: M128i): M128i
proc mm_srli_epi32(a: M128i, count: cint): M128i
proc mm_rcp_ps(a: M128): M128
proc mm_add_pd(a, b: M128d): M128d
proc mm_sqrt_pd(a: M128d): M128d
proc mm_storeu_pd(p: ptr float, a: M128d)
proc mm256_cvtepi32_pd(a: M128i): M256d
proc mm256_cvtpd_ps(a: M256d): M128
proc mm256_cvtps_pd(a: M128): M256d
proc mm256_set1_pd(a: float): M256d
proc mm256_add_pd(a, b: M256d): M256d
proc mm256_sub_pd(a, b: M256d): M256d
proc mm256_mul_pd(a, b: M256d): M256d
proc mm256_hadd_pd(a, b: M256d): M256d
proc mm256_permute_pd(a: M256d, control: cint): M256d
proc mm256_permute2f128_pd(a, b: M256d, control: cint): M256d
proc mm256_blend_pd(a, b: M256d, control: cint): M256d
proc mm256_unpacklo_pd(a, b: M256d): M256d
proc mm256_unpackhi_pd(a, b: M256d): M256d
proc mm256_extractf128_pd(a: M256d, index: cint): M128d
{.pop.}

type
  Vector = ptr UncheckedArray[M256d] ## n doubles, padded with zeros to a multiple of 4

  Barrier = object
    lock: Lock
    cond: Cond
    parties, waiting, generation: int

  Shared = object
    n, blocks: int
    u, v, tmp: Vector
    barrier: Barrier

  Task = object
    shared: ptr Shared
    first, last: int ## range of 4-row blocks owned by the thread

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

proc evalA(i, j: M128i): M256d {.inline.} =
  ## Four denominators of the matrix A at once.
  let
    ip1 = mm_add_epi32(i, mm_set1_epi32(1))
    product = mm_mullo_epi32(mm_add_epi32(i, j), mm_add_epi32(ip1, j))
  mm256_cvtepi32_pd(mm_add_epi32(mm_srli_epi32(product, 1), ip1))

proc kernel(u: M256d, s: var array[4, M256d], r: array[4, M256d]) {.inline.} =
  ## Adds to the four row sums the products of a 4x4 block of A with u.
  var f, p: array[4, M256d]
  # f[i] holds the product of the other denominators of r[i], p[i] the product of all.
  for i in 0 ..< 4:
    f[i] = mm256_permute_pd(r[i], 0b0101)
    p[i] = mm256_mul_pd(r[i], f[i])
    let t = mm256_permute2f128_pd(p[i], p[i], 0x01)
    f[i] = mm256_mul_pd(mm256_mul_pd(t, f[i]), u)
    p[i] = mm256_mul_pd(t, p[i])

  var
    x = mm256_blend_pd(p[0], p[1], 0b1010)
    y = mm256_blend_pd(p[2], p[3], 0b1010)
    z = mm256_blend_pd(x, y, 0b1100)
  # Approximate reciprocal, refined with a variation of Goldschmidt's algorithm.
  x = mm256_cvtps_pd(mm_rcp_ps(mm256_cvtpd_ps(z)))
  var w = mm256_mul_pd(x, z)
  y = mm256_set1_pd(3.0)
  z = mm256_mul_pd(w, x)
  w = mm256_sub_pd(w, y)
  x = mm256_mul_pd(x, y)
  z = mm256_add_pd(mm256_mul_pd(z, w), x)

  # Broadcast each reciprocal over its row.
  x = mm256_unpacklo_pd(z, z)
  y = mm256_unpackhi_pd(z, z)
  w = mm256_permute2f128_pd(x, x, 1)
  z = mm256_permute2f128_pd(y, y, 1)
  p[0] = mm256_blend_pd(x, w, 0b1100)
  p[1] = mm256_blend_pd(y, z, 0b1100)
  p[2] = mm256_blend_pd(x, w, 0b0011)
  p[3] = mm256_blend_pd(y, z, 0b0011)

  for i in 0 ..< 4:
    s[i] = mm256_add_pd(s[i], mm256_mul_pd(f[i], p[i]))

proc multiply(task: Task, source, target: Vector, transposed: static bool) =
  ## target = A * source (or its transpose) for the rows of the task.
  let shared = task.shared
  for blk in task.first ..< task.last:
    let i = int32(4 * blk)
    var s: array[4, M256d]
    for k in 0 ..< 4:
      s[k] = mm256_set1_pd(0.0)
    for jb in 0 ..< shared.blocks:
      let
        j = int32(4 * jb)
        columns = mm_setr_epi32(j, j + 1, j + 2, j + 3)
      var r: array[4, M256d]
      for k in 0 ..< 4:
        let row = mm_set1_epi32(i + int32(k))
        r[k] = when transposed: evalA(columns, row) else: evalA(row, columns)
      kernel(source[jb], s, r)
    let
      t0 = mm256_hadd_pd(s[0], s[1])
      t1 = mm256_hadd_pd(s[2], s[3])
    target[blk] = mm256_add_pd(mm256_permute2f128_pd(t0, t1, 0x21),
                               mm256_blend_pd(t0, t1, 0b1100))
  # Clear the values past n.
  if task.last == shared.blocks and task.first < task.last:
    let values = cast[ptr UncheckedArray[float]](target)
    for i in shared.n ..< 4 * shared.blocks:
      values[i] = 0.0

proc multiplyAtA(task: Task, source, target: Vector) =
  let shared = task.shared
  multiply(task, source, shared.tmp, false)
  wait(shared.barrier)
  multiply(task, shared.tmp, target, true)
  wait(shared.barrier)

proc powerMethod(task: Task) {.thread.} =
  let shared = task.shared
  for _ in 1 .. 10:
    multiplyAtA(task, shared.u, shared.v)
    multiplyAtA(task, shared.v, shared.u)

proc threadCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc spectralNorm(n: int): float =
  # The indices are computed in 32 bits, as in the original program.
  doAssert n > 0 and n <= 32_000, "n must be in 1..32000"
  let blocks = (n + 3) div 4
  var
    u = newSeq[M256d](blocks)
    v = newSeq[M256d](blocks)
    tmp = newSeq[M256d](blocks)
  let values = cast[ptr UncheckedArray[float]](addr u[0])
  for i in 0 ..< 4 * blocks:
    values[i] = if i < n: 1.0 else: 0.0
  for i in 0 ..< blocks:
    v[i] = mm256_set1_pd(0.0)
    tmp[i] = mm256_set1_pd(0.0)

  let count = min(threadCount(), blocks)
  var shared = Shared(n: n, blocks: blocks,
                      u: cast[Vector](addr u[0]),
                      v: cast[Vector](addr v[0]),
                      tmp: cast[Vector](addr tmp[0]))
  initLock(shared.barrier.lock)
  initCond(shared.barrier.cond)
  shared.barrier.parties = count

  proc task(t: int): Task =
    Task(shared: addr shared, first: blocks * t div count, last: blocks * (t + 1) div count)

  let own = task(0)
  var threads = newSeq[Thread[Task]](count - 1)
  for t in 1 ..< count:
    createThread(threads[t - 1], powerMethod, task(t))
  powerMethod(own)
  joinThreads(threads)
  deinitCond(shared.barrier.cond)
  deinitLock(shared.barrier.lock)

  var
    uv = mm256_set1_pd(0.0)
    vv = mm256_set1_pd(0.0)
  for i in 0 ..< blocks:
    uv = mm256_add_pd(uv, mm256_mul_pd(u[i], v[i]))
    vv = mm256_add_pd(vv, mm256_mul_pd(v[i], v[i]))
  let z = mm256_hadd_pd(uv, vv)
  var r: array[2, float]
  mm_storeu_pd(addr r[0], mm_sqrt_pd(mm_add_pd(mm256_extractf128_pd(z, 0),
                                              mm256_extractf128_pd(z, 1))))
  r[0] / r[1]

proc main() =
  let n = if paramCount() > 0: parseInt(paramStr(1)) else: 100
  stdout.write(formatFloat(spectralNorm(n), ffDecimal, 9), "\n")

main()
