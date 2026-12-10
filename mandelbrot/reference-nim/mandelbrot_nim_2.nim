# The Computer Language Benchmarks Game, mandelbrot.
#
# Nim version of the algorithm of the Rust #4 program: eight pixels at a time (two AVX
# registers), the escape test every four iterations being tried only after a byte
# without any pixel of the set. The worker threads take the rows from an atomic counter.

import std/[atomics, cpuinfo, os, strutils, typedthreads]

type M256d {.importc: "__m256d", header: "immintrin.h", bycopy.} = object

{.push importc: "_$1", header: "immintrin.h", nodecl.}
proc mm256_set1_pd(a: float): M256d
proc mm256_setr_pd(a, b, c, d: float): M256d
proc mm256_add_pd(a, b: M256d): M256d
proc mm256_sub_pd(a, b: M256d): M256d
proc mm256_mul_pd(a, b: M256d): M256d
proc mm256_cmp_pd(a, b: M256d, predicate: cint): M256d
proc mm256_movemask_pd(a: M256d): cint
{.pop.}

const CmpLessEqualOrdered = 18.cint # _CMP_LE_OQ

type
  Column = object
    ## Real parts of eight pixels, in reverse order (the leftmost one is the last lane
    ## of `high`) so that the movemasks give the bits in the order of the PBM format.
    low, high: M256d

  Image = object
    rowBytes, size: int
    step: float
    columns: ptr UncheckedArray[Column]
    pixels: ptr UncheckedArray[uint8]
    nextRow: Atomic[int]

template inside(norm: M256d): cint =
  mm256_movemask_pd(mm256_cmp_pd(norm, mm256_set1_pd(4.0), CmpLessEqualOrdered))

proc mandel8(column: Column, ci: M256d, last: uint8): uint8 =
  var
    zr0 = column.low
    zr1 = column.high
    zi0 = ci
    zi1 = ci
    tr0 = mm256_mul_pd(zr0, zr0)
    tr1 = mm256_mul_pd(zr1, zr1)
    ti0 = mm256_mul_pd(zi0, zi0)
    ti1 = mm256_mul_pd(zi1, zi1)

  template iterate() =
    zi0 = mm256_add_pd(mm256_mul_pd(mm256_add_pd(zr0, zr0), zi0), ci)
    zi1 = mm256_add_pd(mm256_mul_pd(mm256_add_pd(zr1, zr1), zi1), ci)
    zr0 = mm256_add_pd(mm256_sub_pd(tr0, ti0), column.low)
    zr1 = mm256_add_pd(mm256_sub_pd(tr1, ti1), column.high)
    tr0 = mm256_mul_pd(zr0, zr0)
    tr1 = mm256_mul_pd(zr1, zr1)
    ti0 = mm256_mul_pd(zi0, zi0)
    ti1 = mm256_mul_pd(zi1, zi1)

  # 49 iterations after z = c: 12 groups of 4, then 1.
  for _ in 1 .. 12:
    iterate()
    iterate()
    iterate()
    iterate()
    if last == 0 and
        (inside(mm256_add_pd(tr0, ti0)) or inside(mm256_add_pd(tr1, ti1))) == 0:
      return 0
  iterate()
  uint8(inside(mm256_add_pd(tr0, ti0)) or (inside(mm256_add_pd(tr1, ti1)) shl 4))

proc render(image: ptr Image) {.thread.} =
  while true:
    let y = image.nextRow.fetchAdd(1, moRelaxed)
    if y >= image.size: break
    let
      ci = mm256_set1_pd(float(y) * image.step - 1.0)
      offset = y * image.rowBytes
    var last = 0'u8
    for x in 0 ..< image.rowBytes:
      last = mandel8(image.columns[x], ci, last)
      image.pixels[offset + x] = last

proc threadCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc main() =
  let
    requested = if paramCount() > 0: parseInt(paramStr(1)) else: 200
    size = (requested + 7) div 8 * 8
    rowBytes = size div 8
    step = 2.0 / float(size)
  doAssert size > 0, "the size must be positive"

  var columns = newSeq[Column](rowBytes)
  for i, column in columns.mpairs:
    template real(k: int): float = float(8 * i + k) * step - 1.5
    column.low = mm256_setr_pd(real(7), real(6), real(5), real(4))
    column.high = mm256_setr_pd(real(3), real(2), real(1), real(0))

  var pixels = newSeqUninit[uint8](size * rowBytes)
  var image = Image(rowBytes: rowBytes, size: size, step: step,
                    columns: cast[ptr UncheckedArray[Column]](addr columns[0]),
                    pixels: cast[ptr UncheckedArray[uint8]](addr pixels[0]))
  image.nextRow.store(0)

  var threads = newSeq[Thread[ptr Image]](min(threadCount(), size) - 1)
  for thread in threads.mitems:
    createThread(thread, render, addr image)
  render(addr image)
  joinThreads(threads)

  # std/syncio puts stdout in binary mode on Windows: "\n" stays a single byte.
  stdout.write("P4\n", size, " ", size, "\n")
  if stdout.writeBuffer(addr pixels[0], pixels.len) != pixels.len:
    quit("write error")

main()
