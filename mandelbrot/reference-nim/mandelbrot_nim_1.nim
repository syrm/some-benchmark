# Adapted from the Programming-Language-Benchmarks program bench/algorithm/mandelbrot/1.nim:
#   https://github.com/hanabi1224/Programming-Language-Benchmarks/blob/main/bench/algorithm/mandelbrot/1.nim
# Licence: Revised BSD license (LICENSE file of that folder; Copyright (c) 2004-2008
# Brent Fulgham, 2005-2019 Isaac Gouy).
# The kernel (add, minus, mul, mbrot8) is the original one. Changes for this repository:
# this header; the PBM bytes are written instead of their MD5 digest; the rows are
# computed by several threads (atomic row counter, BENCH_CPU or the number
# of processors), because the programs it is compared with are multithreaded; `auto`
# return types are written out or removed.

import std/[atomics, cpuinfo, os, strutils, strformat, typedthreads]

proc add(a: array[8, float64], b: array[8, float64], r: var array[8,
    float64]) =
  for i in 0..<8:
    r[i] = a[i] + b[i]

proc minus(a: array[8, float64], b: array[8, float64], r: var array[8,
    float64]) =
  for i in 0..<8:
    r[i] = a[i] - b[i]

proc mul(a: array[8, float64], b: array[8, float64], r: var array[8,
    float64]) =
  for i in 0..<8:
    r[i] = a[i] * b[i]

proc mbrot8(cr: array[8, float64], civ: float64): byte =
  var ci: array[8, float64] = [civ, civ, civ, civ, civ, civ, civ, civ]
  var zr: array[8, float64]
  var zi: array[8, float64]
  var tr: array[8, float64]
  var ti: array[8, float64]
  var absz: array[8, float64]
  var tmp: array[8, float64]
  for _ in 0..<10:
    for _ in 0..<5:
      add(zr, zr, tmp)
      mul(tmp, zi, tmp)
      add(tmp, ci, zi)

      minus(tr, ti, tmp)
      add(tmp, cr, zr)

      mul(zr, zr, tr)
      mul(zi, zi, ti)
    add(tr, ti, absz)
    var terminate = true
    for i in 0..<8:
      if absz[i] <= 4.0:
        terminate = false
        break
    if terminate:
      return byte(0)
  var accu = byte(0)
  for i in 0..<8:
    if absz[i] <= 4.0:
      accu = accu or byte(0x80 shr i)
    else:
      accu = accu or byte(0)
  accu

type
  Image = object
    n, rowBytes: int
    inv: float64
    xloc: ptr UncheckedArray[array[8, float64]]
    rows: ptr UncheckedArray[char]
    nextRow: Atomic[int]

proc render(image: ptr Image) {.thread.} =
  while true:
    let row = image.nextRow.fetchAdd(1, moRelaxed)
    if row >= image.n: break
    let ci = float64(row) * image.inv - 1.0
    for i in 0..<image.rowBytes:
      image.rows[row * image.rowBytes + i] = char(mbrot8(image.xloc[i], ci))

proc threadCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc main() =
  var n = if paramCount() > 0: parseInt(paramStr(1)) else: 200
  n = (n+7) div 8 * 8
  doAssert n > 0, "the size must be positive"

  let chunk_size = n div 8
  let inv = 2.0 / float64(n)

  var xloc = newSeq[array[8, float64]](chunk_size)
  for i in 0..<n:
    xloc[i div 8][i mod 8] = float64(i) * inv - 1.5

  var rows = newString(n * chunk_size)
  var image = Image(n: n, rowBytes: chunk_size, inv: inv,
                    xloc: cast[ptr UncheckedArray[array[8, float64]]](addr xloc[0]),
                    rows: cast[ptr UncheckedArray[char]](addr rows[0]))
  image.nextRow.store(0)

  var threads = newSeq[Thread[ptr Image]](min(threadCount(), n) - 1)
  for thread in threads.mitems:
    createThread(thread, render, addr image)
  render(addr image)
  joinThreads(threads)

  # std/syncio puts stdout in binary mode on Windows: "\n" stays a single byte.
  echo &"P4\n{n} {n}"
  if stdout.writeBuffer(addr rows[0], rows.len) != rows.len:
    quit("write error")

main()
