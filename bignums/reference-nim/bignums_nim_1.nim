# Same workload as examples/bignums/java/Calculations.java in Nim. The standard library has no big
# numbers: GMP integers are called through the foreign function interface, and the few decimal
# operations of java.math used here (HALF_EVEN rounding to a precision) are built on them.
import std/[monotimes, strutils]

{.passL: "-lgmp".}

type
  Mpz {.importc: "__mpz_struct", header: "<gmp.h>".} = object
  BigInt = object
    ## A GMP integer cleared when it goes out of scope.
    z: Mpz

proc mpz_init(x: ptr Mpz) {.importc, header: "<gmp.h>".}
proc mpz_clear(x: ptr Mpz) {.importc, header: "<gmp.h>".}
proc mpz_set(r, a: ptr Mpz) {.importc, header: "<gmp.h>".}
proc mpz_set_ui(r: ptr Mpz, v: culong) {.importc, header: "<gmp.h>".}
proc mpz_swap(a, b: ptr Mpz) {.importc, header: "<gmp.h>".}
proc mpz_add(r, a, b: ptr Mpz) {.importc, header: "<gmp.h>".}
proc mpz_add_ui(r, a: ptr Mpz, b: culong) {.importc, header: "<gmp.h>".}
proc mpz_mul(r, a, b: ptr Mpz) {.importc, header: "<gmp.h>".}
proc mpz_mul_ui(r, a: ptr Mpz, b: culong) {.importc, header: "<gmp.h>".}
proc mpz_mul_2exp(r, a: ptr Mpz, bits: culong) {.importc, header: "<gmp.h>".}
proc mpz_ui_pow_ui(r: ptr Mpz, base, exponent: culong) {.importc, header: "<gmp.h>".}
proc mpz_tdiv_q(q, n, d: ptr Mpz) {.importc, header: "<gmp.h>".}
proc mpz_tdiv_qr(q, r, n, d: ptr Mpz) {.importc, header: "<gmp.h>".}
proc mpz_cmp(a, b: ptr Mpz): cint {.importc, header: "<gmp.h>".}
proc mpz_cmpabs(a, b: ptr Mpz): cint {.importc, header: "<gmp.h>".}
proc mpz_tstbit(a: ptr Mpz, bit: culong): cint {.importc, header: "<gmp.h>".}
proc mpz_sizeinbase(a: ptr Mpz, base: cint): csize_t {.importc, header: "<gmp.h>".}
proc mpz_get_str(buffer: cstring, base: cint, a: ptr Mpz): cstring {.importc, header: "<gmp.h>".}

proc `=destroy`(x: BigInt) =
  # A moved-from value is all zeros, which mpz_clear accepts (nothing allocated).
  mpz_clear(addr x.z)

proc `=copy`(dest: var BigInt, source: BigInt) {.error.}

template p(x: BigInt): ptr Mpz = addr x.z

proc initBig(value: culong = 0): BigInt =
  mpz_init(addr result.z)
  mpz_set_ui(addr result.z, value)

proc toString(x: BigInt): string =
  var buffer = newString(int(mpz_sizeinbase(x.p, 10)) + 2)
  discard mpz_get_str(cstring(buffer), 10, x.p)
  buffer.setLen(len(cstring(buffer)))
  buffer

# Decimal arithmetic on non-negative values: unscaled * 10^exponent.

type Decimal = object
  unscaled: BigInt
  exponent: int

const Precision = 1010

var powers: seq[BigInt]  # powers[k] = 10^k, filled on demand (0 means not computed yet)
var computed: seq[bool]

proc ensurePower(k: int) =
  if k >= powers.len:
    let old = powers.len
    powers.setLen(k + 1)
    computed.setLen(k + 1)
    for i in old .. k:
      powers[i] = initBig()
  if not computed[k]:
    mpz_ui_pow_ui(powers[k].p, 10, culong(k))
    computed[k] = true

template pow10(k: int): ptr Mpz =
  (ensurePower(k); powers[k].p)

proc digitCount(x: BigInt): int =
  ## Number of decimal digits of a positive integer (mpz_sizeinbase may be one too large).
  result = int(mpz_sizeinbase(x.p, 10))
  if result > 1 and mpz_cmpabs(x.p, pow10(result - 1)) < 0:
    dec result

proc roundHalfEven(quotient: var BigInt, remainder, divisor: BigInt, exponent: var int) =
  ## Rounds a quotient of at most Precision digits, given the discarded fraction remainder/divisor.
  var twice = initBig()
  mpz_mul_2exp(twice.p, remainder.p, 1)
  let order = mpz_cmp(twice.p, divisor.p)
  if order > 0 or (order == 0 and mpz_tstbit(quotient.p, 0) != 0):
    mpz_add_ui(quotient.p, quotient.p, 1)
    if mpz_cmp(quotient.p, pow10(Precision)) == 0:
      mpz_tdiv_q(quotient.p, quotient.p, pow10(1))
      inc exponent

proc rounded(unscaled: sink BigInt, exponent: int): Decimal =
  let drop = digitCount(unscaled) - Precision
  if drop <= 0:
    return Decimal(unscaled: unscaled, exponent: exponent)
  var quotient = initBig()
  var remainder = initBig()
  var divisor = initBig()
  mpz_set(divisor.p, pow10(drop))
  mpz_tdiv_qr(quotient.p, remainder.p, unscaled.p, divisor.p)
  var e = exponent + drop
  roundHalfEven(quotient, remainder, divisor, e)
  Decimal(unscaled: quotient, exponent: e)

proc add(a, b: Decimal): Decimal =
  ## Exact sum rounded to the precision.
  var sum = initBig()
  if a.exponent >= b.exponent:
    mpz_mul(sum.p, a.unscaled.p, pow10(a.exponent - b.exponent))
    mpz_add(sum.p, sum.p, b.unscaled.p)
    rounded(sum, b.exponent)
  else:
    mpz_mul(sum.p, b.unscaled.p, pow10(b.exponent - a.exponent))
    mpz_add(sum.p, sum.p, a.unscaled.p)
    rounded(sum, a.exponent)

proc divide(a, b: Decimal): Decimal =
  ## Quotient of positive values rounded to the precision.
  var shift = Precision - (digitCount(a.unscaled) - digitCount(b.unscaled))
  var numerator = initBig()
  var divisor = initBig()
  var quotient = initBig()
  var remainder = initBig()
  while true:
    if shift >= 0:
      mpz_mul(numerator.p, a.unscaled.p, pow10(shift))
      mpz_set(divisor.p, b.unscaled.p)
    else:
      mpz_set(numerator.p, a.unscaled.p)
      mpz_mul(divisor.p, b.unscaled.p, pow10(-shift))
    mpz_tdiv_qr(quotient.p, remainder.p, numerator.p, divisor.p)
    let digits = digitCount(quotient)
    if digits == Precision:
      break
    shift += Precision - digits
  var exponent = a.exponent - b.exponent - shift
  roundHalfEven(quotient, remainder, divisor, exponent)
  Decimal(unscaled: quotient, exponent: exponent)

proc toScaleDown(x: Decimal, scale: int): string =
  ## Plain notation with exactly `scale` decimals, truncated (setScale(scale, DOWN).toString()).
  var integer = initBig()
  let shift = x.exponent + scale
  if shift >= 0:
    mpz_mul(integer.p, x.unscaled.p, pow10(shift))
  else:
    mpz_tdiv_q(integer.p, x.unscaled.p, pow10(-shift))
  var digits = toString(integer)
  if digits.len <= scale:
    digits = repeat('0', scale + 1 - digits.len) & digits
  digits[0 ..< digits.len - scale] & "." & digits[digits.len - scale .. ^1]

proc decimal(unscaled: culong, exponent = 0): Decimal =
  Decimal(unscaled: initBig(unscaled), exponent: exponent)

proc digitSum(t: string): int64 =
  for ch in t:
    result += int64(ord(ch) - ord('0'))

proc tail(t: string, n: int): string =
  t[t.len - n .. ^1]

proc main() =
  let start = getMonoTime().ticks

  var f = initBig(1)
  for k in 2 .. 6000:
    mpz_mul_ui(f.p, f.p, culong(k))
  let ft = toString(f)
  echo "6000!: ", ft.len, " digits, sum ", digitSum(ft)

  var a = initBig(0)
  var b = initBig(1)
  for k in 0 ..< 100000:
    mpz_add(a.p, a.p, b.p)
    mpz_swap(a.p, b.p)
  let fibt = toString(a)
  echo "fib(100000): ", fibt.len, " digits, last ", tail(fibt, 20)

  let two = decimal(2)
  var x = decimal(14, -1)
  for k in 0 ..< 12:
    x = divide(add(x, divide(two, x)), two)
  let rt = toScaleDown(x, 1000)
  echo "sqrt(2): ", rt[0 ..< 12], " ... ", tail(rt, 20)

  var e = decimal(1)
  var term = decimal(1)
  for k in 1 ..< 460:
    term = divide(term, decimal(culong(k)))
    e = add(e, term)
  let et = toScaleDown(e, 1000)
  echo "e: ", et[0 ..< 12], " ... ", tail(et, 20)

  stderr.writeLine("time (ms): " & $((getMonoTime().ticks - start) div 1000000))

main()
