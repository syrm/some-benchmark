# zstd, écosystème eco-single (SPEC.md, annexe A.16), with the Nimble package zstd 0.9.0
# (wltsmrz/nim_zstd), a binding of libzstd (-d:useExternalZstd: the system's libzstd), and its
# context API. One 64-bit LCG generates a text corpus (words and numbers, sentences, lines of about
# 72 columns), then a binary corpus (32-byte records), of m MiB each. For each corpus: its FNV-1a
# hash, then for level 1 and level 3 a ZSTD_CCtx (the level's default parameters, checksum on,
# content size by default, ZSTD_c_nbWorkers left at its default 0: one thread) compresses it with
# ZSTD_compress2 once, then r times (timed), each time into a frame of its own, kept; the corpus's
# ZSTD_DCtx, reused, decompresses the first frame, then the r others (timed), into one preallocated
# buffer, compared with the corpus after each decompression. The round trip is ok if every output
# equals the corpus and every frame descriptor declares the checksum and the content size.
# Arguments: m and r. Standard output: hashes and round trip checks; standard error: libzstd
# version, sizes, ratios and best throughputs (MB = 10^6 bytes).
# Non vérifié : écrit sans toolchain Nim.
import std/[monotimes, os, strutils, times]
import zstd/[common, compress, decompress]

# The package binds neither ZSTD_CCtx_setParameter nor ZSTD_compress2: without them no frame has a
# checksum (its compress procs call ZSTD_compressCCtx, which ignores every parameter but the level).
# Both are declared here from zstd.h, on the package's ZSTD_CCtx; the values are those of zstd.h.
const
  ZSTD_c_compressionLevel = 100.cint
  ZSTD_c_checksumFlag = 201.cint

proc ZSTD_CCtx_setParameter(cctx: ptr ZSTD_CCtx, param: cint, value: cint): csize_t {.importc, header: "zstd.h", cdecl.}
proc ZSTD_compress2(cctx: ptr ZSTD_CCtx, dst: pointer, dstCapacity: csize_t, src: pointer,
                    srcSize: csize_t): csize_t {.importc, header: "zstd.h", cdecl.}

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

proc putWord(output: var seq[byte], p: var int, word: openArray[char], capital: bool) =
  ## Writes the bytes of word at output[p..] while p < output.len, the first minus 32 if capital
  ## and if it is at least 97.
  for i, ch in word:
    if p >= output.len:
      break
    var c = byte(ch)
    if i == 0 and capital and c >= 97:
      c -= 32
    output[p] = c
    inc p

proc text(size: int): seq[byte] =
  result = newSeq[byte](size)
  var p = 0
  var column, left = 0'u64
  var capital = true
  var digits: array[12, char]
  while p < size:
    if left == 0:
      left = 4 + next() mod 16
      capital = true
    let r = next()
    var n: int
    if (r shr 12) mod 16 == 0:
      var v = (r shr 16) mod 100000
      var start = digits.len
      while true:
        dec start
        digits[start] = char(ord('0') + int(v mod 10))
        v = v div 10
        if v == 0:
          break
      n = digits.len - start
      putWord(result, p, digits.toOpenArray(start, digits.high), capital)
    else:
      let i = int(((r and 63) * ((r shr 6) and 63)) shr 6)
      n = Words[i].len
      putWord(result, p, Words[i], capital)
    capital = false
    column += uint64(n)
    dec left
    if left == 0 and p < size:
      result[p] = byte('.')
      inc p
      inc column
    if p < size:
      if column >= 72:
        result[p] = byte('\n')
        column = 0
      else:
        result[p] = byte(' ')
        inc column
      inc p

const Tags = ["alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta", "iota", "kappa", "lambda",
  "mu", "nu", "xi", "omicron", "pi"]

proc put(b: var seq[byte], p: int, v: uint64, n: int) =
  ## Writes the n low bytes of v at b[p..], little-endian.
  for i in 0 ..< n:
    b[p + i] = byte((v shr (8 * i)) and 0xFF)

proc binary(size: int): seq[byte] =
  result = newSeq[byte](size)
  var t = 1700000000'u64
  var v = 1'u64 shl 31
  for i in 0 ..< size div 32:
    let p = i * 32
    let r = next()
    t += r mod 1000
    v = v + (r shr 10) mod 201 - 100
    put(result, p, uint64(i), 4)
    put(result, p + 4, t, 4)
    put(result, p + 8, v, 4)
    put(result, p + 12, ((r shr 18) mod 8) * 257, 2)
    put(result, p + 14, 1'u64 shl ((r shr 21) mod 4), 2)
    let tag = int((r shr 23) mod 16)
    for k in 0 ..< min(Tags[tag].len, 8):
      result[p + 16 + k] = byte(Tags[tag][k])
    if (r shr 27) mod 2 == 0:
      put(result, p + 24, next(), 4)
      put(result, p + 28, next(), 4)

proc fnv(b: openArray[byte]): uint64 =
  result = 0xCBF29CE484222325'u64
  for x in b:
    result = (result xor uint64(x)) * 0x100000001B3'u64

proc declaresChecksumAndSize(frame: openArray[byte]): bool =
  ## The frame descriptor (5th byte, RFC 8878) declares the checksum (bit 2) and the content size
  ## (Frame_Content_Size_flag, bits 7-6, or Single_Segment_flag, bit 5).
  let d = frame[4]
  (d and 0x04) != 0 and ((d shr 6) != 0 or (d and 0x20) != 0)

proc run(name: string, data: seq[byte], runs: int) =
  let size = data.len
  echo name, ": ", size, " bytes, fnv ", toHex(fnv(data)).toLowerAscii()
  let d = new_decompress_context()
  var back = newSeq[byte](size)
  let bound = int(ZSTD_compressBound(csize_t(size)))
  for level in [1, 3]:
    let c = new_compress_context()
    discard ZSTD_CCtx_setParameter(c, ZSTD_c_compressionLevel, cint(level))
    discard ZSTD_CCtx_setParameter(c, ZSTD_c_checksumFlag, 1)
    var frames = newSeq[seq[byte]](runs + 1)
    for z in frames.mitems:
      z = newSeq[byte](bound)
    var bestC, bestD = high(int64)
    for k in 0 .. runs:
      let t0 = getMonoTime()
      let n = ZSTD_compress2(c, frames[k][0].addr, csize_t(bound), data[0].addr, csize_t(size))
      let t = inNanoseconds(getMonoTime() - t0)
      if ZSTD_isError(n):
        quit("ZSTD_compress2: " & $ZSTD_getErrorName(n))
      frames[k].setLen(int(n))
      if k > 0:
        bestC = min(bestC, t)
    var ok = true
    for k in 0 .. runs:
      let t0 = getMonoTime()
      let n = ZSTD_decompressDCtx(d, back[0].addr, csize_t(size), frames[k][0].addr, csize_t(frames[k].len))
      let t = inNanoseconds(getMonoTime() - t0)
      if k > 0:
        bestD = min(bestD, t)
      ok = n == csize_t(size) and equalMem(back[0].addr, data[0].addr, size) and
        declaresChecksumAndSize(frames[k]) and ok
    echo "  level ", level, ": round trip ", (if ok: "ok" else: "FAILED")
    let zn = frames[0].len
    stderr.writeLine("nim ", name, " level ", level, ": ", size, " -> ", zn, " bytes, ratio ",
      formatFloat(size / zn, ffDecimal, 3), ", compress ", formatFloat(size.float * 1e3 / bestC.float, ffDecimal, 1),
      " MB/s, decompress ", formatFloat(size.float * 1e3 / bestD.float, ffDecimal, 1), " MB/s")
    discard free_context(c)
  discard free_context(d)

proc main() =
  let mib = if paramCount() > 0: parseInt(paramStr(1)) else: 8
  let runs = if paramCount() > 1: parseInt(paramStr(2)) else: 10
  stderr.writeLine("libzstd ", ZSTD_versionNumber())
  let size = mib * 1048576
  run("text", text(size), runs)
  run("binary", binary(size), runs)

main()
