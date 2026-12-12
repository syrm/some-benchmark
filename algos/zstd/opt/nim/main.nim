# Optimized table (see algos/OPT.md): the two corpora are generated first, in order (one generator),
# then the four (corpus, level) round trips, each with contexts and buffers of its own, are run by
# BENCH_CPU threads (std/typedthreads) from an atomic counter; the lines are printed in the order of
# the single-thread program. Reference of examples/algos/zstd in Nim: the same corpora and work as
# ZstdBench.tenor, with the reference implementation libzstd called through the foreign function
# interface (contexts reused, one frame per corpus with its content size and checksum). Arguments:
# corpus size in MiB (default 8), number of timed runs (default 10). Standard output: corpus
# checksums and round trip checks (identical to the Tenor program); standard error: sizes, ratios
# and best throughputs (MB = 10^6 bytes).
import std/[atomics, cpuinfo, monotimes, os, strutils, typedthreads]

{.passL: "-lzstd".}

type
  CCtx {.importc: "ZSTD_CCtx", header: "<zstd.h>", incompleteStruct.} = object
  DCtx {.importc: "ZSTD_DCtx", header: "<zstd.h>", incompleteStruct.} = object

var
  ZSTD_c_compressionLevel {.importc, header: "<zstd.h>".}: cint
  ZSTD_c_checksumFlag {.importc, header: "<zstd.h>".}: cint

proc ZSTD_compressBound(srcSize: csize_t): csize_t {.importc, header: "<zstd.h>".}
proc ZSTD_createCCtx(): ptr CCtx {.importc, header: "<zstd.h>".}
proc ZSTD_freeCCtx(cctx: ptr CCtx): csize_t {.importc, header: "<zstd.h>", discardable.}
proc ZSTD_createDCtx(): ptr DCtx {.importc, header: "<zstd.h>".}
proc ZSTD_freeDCtx(dctx: ptr DCtx): csize_t {.importc, header: "<zstd.h>", discardable.}
proc ZSTD_CCtx_setParameter(cctx: ptr CCtx, param: cint, value: cint): csize_t {.
  importc, header: "<zstd.h>", discardable.}
proc ZSTD_compress2(cctx: ptr CCtx, dst: pointer, dstCapacity: csize_t, src: pointer,
  srcSize: csize_t): csize_t {.importc, header: "<zstd.h>".}
proc ZSTD_decompressDCtx(dctx: ptr DCtx, dst: pointer, dstCapacity: csize_t, src: pointer,
  srcSize: csize_t): csize_t {.importc, header: "<zstd.h>".}
proc ZSTD_isError(code: csize_t): cuint {.importc, header: "<zstd.h>".}
proc ZSTD_getErrorName(code: csize_t): cstring {.importc, header: "<zstd.h>".}

proc now(): uint64 = uint64(getMonoTime().ticks)

var state = 0x9E3779B97F4A7C15'u64

proc next(): uint64 =
  ## Next 31 random bits (64-bit LCG of Knuth's MMIX, high bits).
  state = state * 6364136223846793005'u64 + 1442695040888963407'u64
  state shr 33

const Words = ["the", "of", "and", "to", "in", "a", "is", "that", "for", "it", "as", "was", "with", "be", "by",
  "on", "not", "he", "this", "are", "or", "his", "from", "at", "which", "but", "have", "an", "had", "they", "you",
  "were", "their", "one", "all", "we", "can", "her", "has", "there", "been", "if", "more", "when", "will", "would",
  "who", "so", "no", "compression", "stream", "window", "literal", "sequence", "offset", "entropy", "table",
  "state", "decoder", "encoder", "frame", "block", "Huffman", "checksum"]

proc text(size: int): seq[uint8] =
  ## Text-like corpus: sentences of 4 to 19 skewed words, some numbers, lines of at most 72 columns.
  result = newSeq[uint8](size)
  var words: array[Words.len, seq[uint8]]
  for i, word in Words:
    for ch in word:
      words[i].add uint8(ord(ch))
  var p = 0
  var column = 0
  var left = 0'u64
  var capital = true
  var digits = newSeq[uint8](12)

  template emit(w: seq[uint8], n: int) =
    var i = 0
    while i < n and p < size:
      var c = w[i]
      if i == 0 and capital and c >= 97:
        c -= 32
      result[p] = c
      inc p
      inc i

  while p < size:
    if left == 0:
      left = 4 + next() mod 16
      capital = true
    let r = next()
    let index = int(((r and 63) * ((r shr 6) and 63)) shr 6)
    var n: int
    if (r shr 12) mod 16 == 0:
      # A number instead of a word.
      var v = (r shr 16) mod 100000
      n = 0
      while true:
        digits[n] = uint8(48 + v mod 10)
        inc n
        v = v div 10
        if v == 0:
          break
      for i in 0 ..< n div 2:
        swap(digits[i], digits[n - 1 - i])
      emit(digits, n)
    else:
      n = words[index].len
      emit(words[index], n)
    capital = false
    column += n
    dec left
    if left == 0 and p < size:
      result[p] = 46
      inc p
      inc column
    if p < size:
      if column >= 72:
        result[p] = 10
        column = 0
      else:
        result[p] = 32
        inc column
      inc p

const Tags = ["alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta", "iota", "kappa", "lambda",
  "mu", "nu", "xi", "omicron", "pi"]

proc put(b: var seq[uint8], p: int, v: uint64, n: int) =
  for i in 0 ..< n:
    b[p + i] = uint8((v shr (8 * i)) and 0xFF)

proc binary(size: int): seq[uint8] =
  ## Binary-like corpus: 32-byte little-endian records (size rounded down to whole records, then zero bytes).
  result = newSeq[uint8](size)
  var time = 1700000000'u64
  var value = 1'u64 shl 31
  for i in 0 ..< size div 32:
    let p = i * 32
    let r = next()
    time += r mod 1000
    value = value + (r shr 10) mod 201 - 100
    put(result, p, uint64(i), 4)
    put(result, p + 4, time, 4)
    put(result, p + 8, value, 4)
    put(result, p + 12, ((r shr 18) mod 8) * 257, 2)
    put(result, p + 14, 1'u64 shl int((r shr 21) mod 4), 2)
    let tag = Tags[int((r shr 23) mod 16)]
    for k in 0 ..< min(tag.len, 8):
      result[p + 16 + k] = uint8(ord(tag[k]))
    if (r shr 27) mod 2 == 0:
      put(result, p + 24, next(), 4)
      put(result, p + 28, next(), 4)

proc fnv(b: seq[uint8]): uint64 =
  ## FNV-1a 64 of the corpus, printed to compare the generators of the references.
  result = 0xCBF29CE484222325'u64
  for x in b:
    result = (result xor uint64(x)) * 0x100000001B3'u64

proc address(b: var seq[uint8]): pointer =
  if b.len == 0: nil else: pointer(addr b[0])

proc run(name: string, data: var seq[uint8], level: cint, runs: uint64): bool =
  let size = data.len
  var back = newSeq[uint8](size)
  let cap = ZSTD_compressBound(csize_t(size))
  var z = newSeq[uint8](int(cap))
  let d = ZSTD_createDCtx()
  let c = ZSTD_createCCtx()
  ZSTD_CCtx_setParameter(c, ZSTD_c_compressionLevel, level)
  ZSTD_CCtx_setParameter(c, ZSTD_c_checksumFlag, 1)
  var zn = ZSTD_compress2(c, address(z), cap, address(data), csize_t(size))
  var bestC = high(uint64)
  var bestD = high(uint64)
  for k in 0'u64 ..< runs:
    let t0 = now()
    zn = ZSTD_compress2(c, address(z), cap, address(data), csize_t(size))
    let t = now() - t0
    if t < bestC:
      bestC = t
  if ZSTD_isError(zn) != 0:
    stderr.writeLine($ZSTD_getErrorName(zn))
    quit(1)
  var n = ZSTD_decompressDCtx(d, address(back), csize_t(size), address(z), zn)
  for k in 0'u64 ..< runs:
    let t0 = now()
    n = ZSTD_decompressDCtx(d, address(back), csize_t(size), address(z), zn)
    let t = now() - t0
    if t < bestD:
      bestD = t
  result = n == csize_t(size) and equalMem(address(back), address(data), size)
  stderr.writeLine("nim " & name & " level " & $level & ": " & $size & " -> " & $zn & " bytes, ratio " &
    formatFloat(float(size) / float(zn), ffDecimal, 3) & ", compress " &
    formatFloat(float(size) * 1000.0 / float(bestC), ffDecimal, 1) & " MB/s, decompress " &
    formatFloat(float(size) * 1000.0 / float(bestD), ffDecimal, 1) & " MB/s")
  ZSTD_freeCCtx(c)
  ZSTD_freeDCtx(d)

const names = ["text", "binary"]

type Jobs = object
  corpora: ptr array[2, seq[uint8]]
  runs: uint64
  next: ptr Atomic[int]
  ok: ptr array[4, bool]

proc work(jobs: Jobs) {.thread.} =
  ## Takes round trips j (corpus j div 2, level 1 or 3) until none is left.
  while true:
    let j = jobs.next[].fetchAdd(1, moRelaxed)
    if j >= 4: break
    jobs.ok[j] = run(names[j div 2], jobs.corpora[][j div 2], cint(1 + 2 * (j mod 2)), jobs.runs)

proc threads(): int =
  result = try: parseInt(getEnv("BENCH_CPU")) except ValueError: 0
  if result <= 0: result = countProcessors()

proc main() =
  let mib = if paramCount() > 0: parseInt(paramStr(1)) else: 8
  let runs = if paramCount() > 1: uint64(parseBiggestUInt(paramStr(2))) else: 10'u64
  let size = mib * 1048576
  var corpora: array[2, seq[uint8]]
  corpora[0] = text(size)
  corpora[1] = binary(size)
  var ok: array[4, bool]
  var next: Atomic[int]
  next.store(0)
  var running = newSeq[Thread[Jobs]](threads())
  for t in 0 ..< running.len:
    createThread(running[t], work, Jobs(corpora: addr corpora, runs: runs, next: addr next, ok: addr ok))
  joinThreads(running)
  for i in 0 ..< 2:
    echo names[i], ": ", corpora[i].len, " bytes, fnv ", toHex(fnv(corpora[i])).toLowerAscii()
    for l in 0 ..< 2:
      echo "  level ", 1 + 2 * l, ": round trip ", (if ok[2 * i + l]: "ok" else: "FAILED")

main()
