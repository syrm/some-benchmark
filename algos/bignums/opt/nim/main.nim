# bignums, optimized table (see algos/OPT.md): the single-thread algorithm, with the 4r computations
# (four per round, every round independent) run by BENCH_CPU threads (std/typedthreads) taking them
# from an atomic counter; the lines of the last round are printed. As in the single-thread table:
# 6000!, fib(100000), sqrt(2) and e to 1000 decimals on multiprecision integers (Newton and a
# fixed-point series), each converted to decimal text, the whole repeated r times, with the
# multiprecision integers of GMP (mpz_t, declared below): Nim has none in its standard library.

import std/[atomics, cpuinfo, os, strutils, typedthreads]

const H = "<gmp.h>"

type Mpz {.importc: "__mpz_struct", header: H.} = object

{.push header: H.}
proc initSet(x: ptr Mpz, value: culong) {.importc: "mpz_init_set_ui".}
proc initSetMpz(x, y: ptr Mpz) {.importc: "mpz_init_set".}
proc init(x: ptr Mpz) {.importc: "mpz_init".}
proc clear(x: ptr Mpz) {.importc: "mpz_clear".}
proc set(r, a: ptr Mpz) {.importc: "mpz_set".}
proc mulUi(r, a: ptr Mpz, b: culong) {.importc: "mpz_mul_ui".}
proc add(r, a, b: ptr Mpz) {.importc: "mpz_add".}
proc tdivQ(q, n, d: ptr Mpz) {.importc: "mpz_tdiv_q".}
proc tdivQUi(q, n: ptr Mpz, d: culong): culong {.importc: "mpz_tdiv_q_ui", discardable.}
proc uiPowUi(r: ptr Mpz, b, e: culong) {.importc: "mpz_ui_pow_ui".}
proc getStr(s: cstring, base: cint, x: ptr Mpz): cstring {.importc: "mpz_get_str".}
{.pop.}
proc cfree(p: pointer) {.importc: "free", header: "<stdlib.h>".}

proc text(x: ptr Mpz): string =
  let c = getStr(nil, 10, x)
  result = $c
  cfree(c)

proc decimals(name, t: string): string =
  name & ": " & t[0] & "." & t[1 .. 10] & " ... " & t[^20 .. ^1]

proc factorial(): string =
  var f: Mpz
  initSet(addr f, 1)
  for k in 2'u .. 6000'u: mulUi(addr f, addr f, k)
  let t = text(addr f)
  clear(addr f)
  var sum = 0
  for c in t: sum += ord(c) - ord('0')
  "6000!: " & $t.len & " digits, sum " & $sum

proc fibonacci(): string =
  var a, b, c: Mpz
  initSet(addr a, 0)
  initSet(addr b, 1)
  init(addr c)
  for k in 0 ..< 100000:
    add(addr c, addr a, addr b)
    set(addr a, addr b)
    set(addr b, addr c)
  let t = text(addr a)
  clear(addr a)
  clear(addr b)
  clear(addr c)
  "fib(100000): " & $t.len & " digits, last " & t[^20 .. ^1]

proc sqrt2(): string =
  var s, x, q: Mpz
  init(addr s)
  uiPowUi(addr s, 10, 2000)
  mulUi(addr s, addr s, 2)
  init(addr x)
  uiPowUi(addr x, 10, 999)
  mulUi(addr x, addr x, 14)
  init(addr q)
  for k in 0 ..< 12:
    tdivQ(addr q, addr s, addr x)
    add(addr x, addr x, addr q)
    tdivQUi(addr x, addr x, 2)
  result = decimals("sqrt(2)", text(addr x))
  clear(addr s)
  clear(addr x)
  clear(addr q)

proc euler(): string =
  var one, term, e: Mpz
  init(addr one)
  uiPowUi(addr one, 10, 1010)
  initSetMpz(addr term, addr one)
  initSetMpz(addr e, addr one)
  for k in 1'u ..< 460'u:
    tdivQUi(addr term, addr term, k)
    add(addr e, addr e, addr term)
  uiPowUi(addr one, 10, 10)
  tdivQ(addr e, addr e, addr one)
  result = decimals("e", text(addr e))
  clear(addr one)
  clear(addr term)
  clear(addr e)

type Worker = object
  r: int
  next: ptr Atomic[int]
  lines: ptr array[4, string]

proc work(w: Worker) {.thread.} =
  ## Takes computations j (round j div 4, kind j mod 4) until none is left; keeps the last round.
  while true:
    let j = w.next[].fetchAdd(1, moRelaxed)
    if j >= 4 * w.r: break
    let line = case j mod 4
      of 0: factorial()
      of 1: fibonacci()
      of 2: sqrt2()
      else: euler()
    if j div 4 == w.r - 1: w.lines[][j mod 4] = line

proc threads(): int =
  result = try: parseInt(getEnv("BENCH_CPU")) except ValueError: 0
  if result <= 0: result = countProcessors()

let r = if paramCount() > 0: parseInt(paramStr(1)) else: 1
var lines: array[4, string]
var next: Atomic[int]
next.store(0)
var running = newSeq[Thread[Worker]](threads())
for t in 0 ..< running.len:
  createThread(running[t], work, Worker(r: r, next: addr next, lines: addr lines))
joinThreads(running)
stdout.write(@lines.join("\n") & "\n")
