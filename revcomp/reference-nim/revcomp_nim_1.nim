# The Computer Language Benchmarks Game
# https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
#
# reverse-complement, Nim version of the C #7 program (by Jeremy Zerfas): the
# main thread reads one sequence at a time, then threads reverse-complement it
# in chunks, from its end, into per-thread buffers (16 characters at a time
# with SSE, as in the C program, then two at a time with a lookup table) and
# write the chunks in order.

import std/[cpuinfo, locks, os, strutils]

const
  ReadSize = 65536
  LineLength = 61                  # nucleotides of a full line and newline
  LinesPerChunk = 8192
  ChunkSize = LinesPerChunk * LineLength
  # Indexed by the character code. Newline (and J) map to newline.
  Complement =
    "          \n                                                     " &
    " TVGH  CD \nM KN   YSAABW R       TVGH  CD \nM KN   YSAABW R"

type
  Bytes = ptr UncheckedArray[byte]

  M128i {.importc: "__m128i", header: "<immintrin.h>", bycopy.} = object

{.push header: "<immintrin.h>".}
proc mm_loadu_si128(p: ptr M128i): M128i {.importc: "_mm_loadu_si128".}
proc mm_storeu_si128(p: ptr M128i, a: M128i) {.importc: "_mm_storeu_si128".}
proc mm_set1_epi8(a: cchar): M128i {.importc: "_mm_set1_epi8".}
proc mm_setr_epi8(a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13,
                  a14, a15: char): M128i {.importc: "_mm_setr_epi8".}
proc mm_shuffle_epi8(a, b: M128i): M128i {.importc: "_mm_shuffle_epi8".}
proc mm_and_si128(a, b: M128i): M128i {.importc: "_mm_and_si128".}
proc mm_cmpgt_epi8(a, b: M128i): M128i {.importc: "_mm_cmpgt_epi8".}
proc mm_blendv_epi8(a, b, mask: M128i): M128i {.importc: "_mm_blendv_epi8".}
{.pop.}

var
  # Complements and swaps two characters at once.
  pairTable: array[65536, uint16]
  # State shared by the threads processing one sequence, guarded by `lock`.
  lock: Lock
  writeFinished: Cond
  sequence: Bytes
  leftToAssign: int
  assignedFront, writtenFront: int   # offsets in `sequence`

proc initPairTable() =
  for i in ord('\n') ..< Complement.len:
    for j in ord('\n') ..< Complement.len:
      pairTable[i shl 8 or j] =
        uint16(ord(Complement[j]) shl 8 or ord(Complement[i]))

template at(base: Bytes, offset: int): untyped = addr base[offset]

proc reverseComplementSpan(dst: Bytes, dstPos: int, src: Bytes, srcEnd: int,
                           length: int) =
  ## Reverse-complements the `length` characters ending before `src[srcEnd]`
  ## into `dst[dstPos ..]`. Newlines are preserved.
  var
    d = dstPos
    s = srcEnd
    n = length
  if (n and 1) != 0:
    dec s
    dst[d] = byte(Complement[int(src[s])])
    inc d
    dec n
  if n >= 16:
    let
      reversal = mm_setr_epi8('\15', '\14', '\13', '\12', '\11', '\10', '\9',
        '\8', '\7', '\6', '\5', '\4', '\3', '\2', '\1', '\0')
      lowBits = mm_set1_epi8(cchar(31))
      fifteen = mm_set1_epi8(cchar(15))
      low = mm_setr_epi8('\0', 'T', 'V', 'G', 'H', '\0', '\0', 'C',
                         'D', '\0', '\n', 'M', '\0', 'K', 'N', '\0')
      high = mm_setr_epi8('\0', '\0', 'Y', 'S', 'A', 'A', 'B', 'W',
                          '\0', 'R', '\0', '\0', '\0', '\0', '\0', '\0')
    while n >= 16:
      s -= 16
      var chunk = mm_loadu_si128(cast[ptr M128i](src.at(s)))
      chunk = mm_and_si128(mm_shuffle_epi8(chunk, reversal), lowBits)
      mm_storeu_si128(cast[ptr M128i](dst.at(d)),
        mm_blendv_epi8(mm_shuffle_epi8(low, chunk),
                       mm_shuffle_epi8(high, chunk),
                       mm_cmpgt_epi8(chunk, fifteen)))
      d += 16
      n -= 16
  while n >= 2:
    s -= 2
    var pair: uint16
    copyMem(addr pair, src.at(s), 2)
    pair = pairTable[int(pair)]
    copyMem(dst.at(d), addr pair, 2)
    d += 2
    n -= 2

proc writeBytes(data: pointer, len: int) =
  if stdout.writeBuffer(data, len) != len:
    quit("write error", 1)

proc processChunks() {.thread.} =
  var buffer = newSeqUninit[byte](ChunkSize)
  let output = cast[Bytes](addr buffer[0])
  while true:
    acquire(lock)
    if leftToAssign == 0:
      release(lock)
      return
    # Nucleotides of the last line of the sequence, and the number missing to
    # make it a full line.
    let
      frontSpan = (leftToAssign - 1) mod LineLength
      rearSpan = LineLength - 1 - frontSpan
      size = min(leftToAssign, ChunkSize)
      chunkEnd = assignedFront
    leftToAssign -= size
    assignedFront -= size
    release(lock)

    var
      left = size
      pos = 0
      src = chunkEnd
    if rearSpan == 0:
      # Only full lines: the newlines are already at the right places.
      reverseComplementSpan(output, pos, sequence, src, left)
      left = 0
    while left >= LineLength:
      reverseComplementSpan(output, pos, sequence, src, frontSpan)
      pos += frontSpan
      src -= frontSpan + 1
      reverseComplementSpan(output, pos, sequence, src, rearSpan)
      pos += rearSpan
      src -= rearSpan
      output[pos] = byte('\n')
      inc pos
      left -= LineLength
    if left != 0:
      reverseComplementSpan(output, pos, sequence, src, frontSpan + 1)

    acquire(lock)
    while writtenFront > chunkEnd:
      wait(writeFinished, lock)
    writeBytes(output, size)
    writtenFront -= size
    broadcast(writeFinished)
    release(lock)

proc findByte(data: Bytes, start, len: int, value: char): int =
  ## Offset of the first `value` in `data[start ..< start + len]`, or -1.
  proc memchr(s: pointer, c: cint, n: csize_t): pointer {.
    importc, header: "<string.h>".}
  if len <= 0:
    return -1
  let found = memchr(data.at(start), cint(ord(value)), csize_t(len))
  if found == nil: -1
  else: cast[int](found) - cast[int](data)

proc processSequence(data: Bytes, size: int, threadCount: int) =
  ## `data` starts with the '>' of the header and ends with the last newline.
  let headerEnd = findByte(data, 0, size, '\n')
  if headerEnd < 0:
    quit("malformed input", 1)
  writeBytes(data, headerEnd + 1)
  sequence = data
  assignedFront = size - 1
  writtenFront = size - 1
  leftToAssign = size - 1 - headerEnd
  var threads = newSeq[Thread[void]](threadCount)
  for t in threads.mitems:
    createThread(t, processChunks)
  joinThreads(threads)

proc processorCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc main() =
  let threadCount = processorCount()
  initPairTable()
  initLock(lock)
  initCond(writeFinished)

  var
    capacity = ReadSize
    size = 0
    data = cast[Bytes](allocShared(capacity))
  while true:
    var bytesRead = stdin.readBuffer(data.at(size), ReadSize)
    if bytesRead <= 0:
      break
    # Each '>' read ends the current sequence, which is then processed.
    while true:
      let start = findByte(data, size, bytesRead, '>')
      if start < 0:
        break
      let preceding = start - size
      size = start
      if size != 0:
        processSequence(data, size, threadCount)
        moveMem(data, data.at(start), bytesRead - preceding)
        size = 0
      inc size
      bytesRead -= preceding + 1
    size += bytesRead
    if size > capacity - ReadSize:
      capacity *= 2
      data = cast[Bytes](reallocShared(data, capacity))
  if size != 0:
    processSequence(data, size, threadCount)
  deallocShared(data)

main()
