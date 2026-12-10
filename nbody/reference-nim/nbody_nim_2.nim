# The Computer Language Benchmarks Game, n-body.
#
# Nim version of the C clang #9 program (contributed by Miles): one AVX register per
# 3D vector, the 10 pairwise distances handled four at a time with an approximate
# reciprocal square root refined in double precision. Single-threaded, like the
# best references.

import std/[os, strutils]

type
  M128 {.importc: "__m128", header: "immintrin.h", bycopy.} = object
  M256d {.importc: "__m256d", header: "immintrin.h", bycopy.} = object

{.push importc: "_$1", header: "immintrin.h", nodecl.}
proc mm_rsqrt_ps(a: M128): M128
proc mm256_cvtpd_ps(a: M256d): M128
proc mm256_cvtps_pd(a: M128): M256d
proc mm256_set1_pd(a: float): M256d
proc mm256_setr_pd(a, b, c, d: float): M256d
proc mm256_add_pd(a, b: M256d): M256d
proc mm256_sub_pd(a, b: M256d): M256d
proc mm256_mul_pd(a, b: M256d): M256d
proc mm256_hadd_pd(a, b: M256d): M256d
proc mm256_permute2f128_pd(a, b: M256d, control: cint): M256d
proc mm256_blend_pd(a, b: M256d, control: cint): M256d
proc mm256_load_pd(p: ptr float): M256d
proc mm256_store_pd(p: ptr float, a: M256d)
{.pop.}

const
  N = 5
  SolarMass = 4.0 * 3.141592653589793 * 3.141592653589793
  DaysPerYear = 365.24
  Pairs = N * (N - 1) div 2

type
  Masses = array[N, float]
  Vectors = array[N, M256d]
  Deltas = array[Pairs + 3, M256d]
  Scalars = array[Pairs + 3, float]

proc rsqrt(s: M256d): M256d {.inline.} =
  ## Single-precision estimate of 1/sqrt(s), refined in double precision.
  let
    x = mm256_cvtps_pd(mm_rsqrt_ps(mm256_cvtpd_ps(s)))
    y = mm256_mul_pd(mm256_mul_pd(s, x), x)
    a = mm256_mul_pd(mm256_mul_pd(y, mm256_set1_pd(0.375)), y)
    b = mm256_sub_pd(mm256_mul_pd(y, mm256_set1_pd(1.25)), mm256_set1_pd(1.875))
  mm256_mul_pd(x, mm256_sub_pd(a, b))

proc sumFour(a, b, c, d: M256d): M256d {.inline.} =
  ## Lane i of the result is the sum of the lanes of the i-th argument.
  let
    t0 = mm256_hadd_pd(a, b)
    t1 = mm256_hadd_pd(c, d)
  mm256_add_pd(mm256_permute2f128_pd(t0, t1, 0x21), mm256_blend_pd(t0, t1, 0b1100))

proc kernel(r: var Deltas, w: var Scalars, p: Vectors) {.inline.} =
  ## Computes the inverse distance of each pair of bodies.
  var k = 0
  for i in 1 ..< N:
    for j in 0 ..< i:
      r[k] = mm256_sub_pd(p[i], p[j])
      inc k
  for k in countup(0, Pairs - 1, 4):
    let z = sumFour(mm256_mul_pd(r[k], r[k]), mm256_mul_pd(r[k + 1], r[k + 1]),
                    mm256_mul_pd(r[k + 2], r[k + 2]), mm256_mul_pd(r[k + 3], r[k + 3]))
    mm256_store_pd(addr w[k], rsqrt(z))

proc energy(m: Masses, p, v: Vectors): float =
  var
    r: Deltas
    w {.align(32).}: Scalars

  for k in 0 ..< N:
    r[k] = mm256_mul_pd(v[k], v[k])
  for k in N ..< N + 3:
    r[k] = mm256_set1_pd(0.0)
  for k in countup(0, N - 1, 4):
    mm256_store_pd(addr w[k], sumFour(r[k], r[k + 1], r[k + 2], r[k + 3]))
  for k in 0 ..< N:
    result += 0.5 * m[k] * w[k]

  for k in Pairs ..< Pairs + 3:
    r[k] = mm256_set1_pd(1.0)
  kernel(r, w, p)
  var k = 0
  for i in 1 ..< N:
    for j in 0 ..< i:
      result -= m[i] * m[j] * w[k]
      inc k

proc advance(steps: int, dt: float, m: Masses, p, v: var Vectors) =
  var
    r: Deltas
    w {.align(32).}: Scalars
    rm: Vectors
  for k in Pairs ..< Pairs + 3:
    r[k] = mm256_set1_pd(1.0)
  let rt = mm256_set1_pd(dt)
  for i in 0 ..< N:
    rm[i] = mm256_set1_pd(m[i])

  for _ in 1 .. steps:
    kernel(r, w, p)
    for k in countup(0, Pairs - 1, 4):
      let x = mm256_load_pd(addr w[k])
      mm256_store_pd(addr w[k], mm256_mul_pd(mm256_mul_pd(x, x), mm256_mul_pd(x, rt)))

    var k = 0
    for i in 1 ..< N:
      for j in 0 ..< i:
        let t = mm256_mul_pd(r[k], mm256_set1_pd(w[k]))
        v[i] = mm256_sub_pd(v[i], mm256_mul_pd(t, rm[j]))
        v[j] = mm256_add_pd(v[j], mm256_mul_pd(t, rm[i]))
        inc k

    for i in 0 ..< N:
      p[i] = mm256_add_pd(p[i], mm256_mul_pd(v[i], rt))

proc body(x, y, z: float): M256d =
  mm256_setr_pd(0.0, x, y, z)

proc velocity(x, y, z: float): M256d =
  body(x * DaysPerYear, y * DaysPerYear, z * DaysPerYear)

proc main() =
  let steps = if paramCount() > 0: parseInt(paramStr(1)) else: 1000

  let m: Masses = [
    SolarMass,                            # sun
    9.54791938424326609e-04 * SolarMass,  # jupiter
    2.85885980666130812e-04 * SolarMass,  # saturn
    4.36624404335156298e-05 * SolarMass,  # uranus
    5.15138902046611451e-05 * SolarMass]  # neptune

  var p: Vectors = [
    body(0.0, 0.0, 0.0),
    body(4.84143144246472090e+00, -1.16032004402742839e+00, -1.03622044471123109e-01),
    body(8.34336671824457987e+00, 4.12479856412430479e+00, -4.03523417114321381e-01),
    body(1.28943695621391310e+01, -1.51111514016986312e+01, -2.23307578892655734e-01),
    body(1.53796971148509165e+01, -2.59193146099879641e+01, 1.79258772950371181e-01)]

  var v: Vectors = [
    body(0.0, 0.0, 0.0),
    velocity(1.66007664274403694e-03, 7.69901118419740425e-03, -6.90460016972063023e-05),
    velocity(-2.76742510726862411e-03, 4.99852801234917238e-03, 2.30417297573763929e-05),
    velocity(2.96460137564761618e-03, 2.37847173959480950e-03, -2.96589568540237556e-05),
    velocity(2.68067772490389322e-03, 1.62824170038242295e-03, -9.51592254519715870e-05)]

  # Offset the momentum of the sun.
  var momentum = mm256_set1_pd(0.0)
  for i in 0 ..< N:
    momentum = mm256_add_pd(momentum, mm256_mul_pd(mm256_set1_pd(m[i]), v[i]))
  v[0] = mm256_mul_pd(momentum, mm256_set1_pd(-1.0 / SolarMass))

  stdout.write(formatFloat(energy(m, p, v), ffDecimal, 9), "\n")
  advance(steps, 0.01, m, p, v)
  stdout.write(formatFloat(energy(m, p, v), ffDecimal, 9), "\n")

main()
