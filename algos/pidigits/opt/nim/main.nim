# pidigits, optimized table (see algos/OPT.md): the program of the single-thread table, since no
# feature of the optimized table applies to this sequential computation; as there (see
# single/README.md): the spigot of Gibbons (num, acc, den), one term per step and one digit test
# with two divisions, with the multiprecision integers of GMP (mpz_t, declared below): Nim has none
# in its standard library.

import std/[os, strutils]

const H = "<gmp.h>"

type Mpz {.importc: "__mpz_struct", header: H.} = object

{.push header: H.}
proc initSet(x: ptr Mpz, value: culong) {.importc: "mpz_init_set_ui".}
proc init(x: ptr Mpz) {.importc: "mpz_init".}
proc addmulUi(r, a: ptr Mpz, b: culong) {.importc: "mpz_addmul_ui".}
proc submulUi(r, a: ptr Mpz, b: culong) {.importc: "mpz_submul_ui".}
proc mulUi(r, a: ptr Mpz, b: culong) {.importc: "mpz_mul_ui".}
proc add(r, a, b: ptr Mpz) {.importc: "mpz_add".}
proc tdivQ(q, n, d: ptr Mpz) {.importc: "mpz_tdiv_q".}
proc cmp(a, b: ptr Mpz): cint {.importc: "mpz_cmp".}
proc getUi(x: ptr Mpz): culong {.importc: "mpz_get_ui".}
{.pop.}

let n = if paramCount() > 0: parseInt(paramStr(1)) else: 27
var numbers: array[5, Mpz]
let
  num = addr numbers[0]
  acc = addr numbers[1]
  den = addr numbers[2]
  d3 = addr numbers[3]
  d4 = addr numbers[4]
initSet(num, 1)
initSet(acc, 0)
initSet(den, 1)
init(d3)
init(d4)
var line = newString(10)
var i = 0
var k = 0'u
var output = ""
while i < n:
  inc k
  let k2 = 2 * k + 1
  addmulUi(acc, num, 2)        # acc = (acc + 2 num) * k2
  mulUi(acc, acc, k2)
  mulUi(den, den, k2)          # den = den * k2
  mulUi(num, num, k)           # num = num * k
  if cmp(num, acc) > 0: continue
  mulUi(d3, num, 3)            # d3 = (3 num + acc) / den
  add(d3, d3, acc)
  tdivQ(d3, d3, den)
  mulUi(d4, num, 4)            # d4 = (4 num + acc) / den
  add(d4, d4, acc)
  tdivQ(d4, d4, den)
  if cmp(d3, d4) != 0: continue
  let digit = getUi(d3)
  line[i mod 10] = char(ord('0') + int(digit))
  inc i
  if i mod 10 == 0: output.add(line & "\t:" & $i & "\n")
  submulUi(acc, den, digit)    # acc = (acc - digit den) * 10
  mulUi(acc, acc, 10)
  mulUi(num, num, 10)          # num = num * 10
if i mod 10 != 0:
  for j in i mod 10 ..< 10: line[j] = ' '
  output.add(line & "\t:" & $i & "\n")
stdout.write(output)
