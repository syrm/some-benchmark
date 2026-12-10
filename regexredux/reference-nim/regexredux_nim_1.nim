# regex-redux, Nim version.
#
# Adapted from bench/algorithm/regex-redux/1.nim of
# Programming-Language-Benchmarks (MIT License), by hanabi1224 and
# contributors:
# https://github.com/hanabi1224/Programming-Language-Benchmarks/blob/main/bench/algorithm/regex-redux/1.nim
#
# Kept: the steps of the program, its patterns and its output. Changes: input
# from stdin; std/re (PCRE1) replaced by PCRE2 with its JIT through FFI, with
# matches counted without building the list of matched strings; and the
# threading of the C #5 Benchmarks Game program (by Jeremy Zerfas, modified by
# Zoltan Herczeg): one thread performs the chain of replacements while the
# others count the variants, one pattern at a time, and it joins the counting
# once its replacements are done.

import std/[atomics, cpuinfo, os, strutils]

const
  H = "<pcre2.h>"
  CountPatterns = [
    "agggtaaa|tttaccct",
    "[cgt]gggtaaa|tttaccc[acg]",
    "a[act]ggtaaa|tttacc[agt]t",
    "ag[act]gtaaa|tttac[agt]ct",
    "agg[act]taaa|ttta[agt]cct",
    "aggg[acg]aaa|ttt[cgt]ccct",
    "agggt[cgt]aa|tt[acg]accct",
    "agggta[cgt]a|t[acg]taccct",
    "agggtaa[cgt]|[acg]ttaccct"]
  Replacements = [
    ("tHa[Nt]", "<4>"),
    ("aND|caN|Ha[DS]|WaS", "<3>"),
    ("a[NSt]|BY", "<2>"),
    ("<[^>]*>", "|"),
    ("\\|[^|][^|]*\\|", "-")]
  JitStackSize = 16384

type
  Code {.importc: "pcre2_code", header: H, incompleteStruct.} = object
  MatchData {.importc: "pcre2_match_data", header: H, incompleteStruct.} = object
  MatchContext {.importc: "pcre2_match_context", header: H,
                 incompleteStruct.} = object
  JitStack {.importc: "pcre2_jit_stack", header: H, incompleteStruct.} = object
  Sptr {.importc: "PCRE2_SPTR", header: H.} = distinct pointer
  Ovector = ptr UncheckedArray[csize_t]

var
  ZeroTerminated {.importc: "PCRE2_ZERO_TERMINATED", header: H.}: csize_t
  JitComplete {.importc: "PCRE2_JIT_COMPLETE", header: H.}: uint32

{.push header: H.}
proc compileCode(pattern: Sptr, length: csize_t, options: uint32,
                 errorCode: ptr cint, errorOffset: ptr csize_t,
                 context: pointer): ptr Code {.importc: "pcre2_compile".}
proc jitCompile(code: ptr Code, options: uint32): cint {.
  importc: "pcre2_jit_compile".}
proc jitMatch(code: ptr Code, subject: Sptr, length, start: csize_t,
              options: uint32, data: ptr MatchData,
              context: ptr MatchContext): cint {.importc: "pcre2_jit_match".}
proc codeFree(code: ptr Code) {.importc: "pcre2_code_free".}
proc matchContextCreate(context: pointer): ptr MatchContext {.
  importc: "pcre2_match_context_create".}
proc matchContextFree(context: ptr MatchContext) {.
  importc: "pcre2_match_context_free".}
proc jitStackCreate(start, maximum: csize_t, context: pointer): ptr JitStack {.
  importc: "pcre2_jit_stack_create".}
proc jitStackAssign(context: ptr MatchContext, callback, data: pointer) {.
  importc: "pcre2_jit_stack_assign".}
proc jitStackFree(stack: ptr JitStack) {.importc: "pcre2_jit_stack_free".}
proc matchDataCreate(pairs: uint32, context: pointer): ptr MatchData {.
  importc: "pcre2_match_data_create".}
proc matchDataFree(data: ptr MatchData) {.importc: "pcre2_match_data_free".}
proc ovectorPointer(data: ptr MatchData): Ovector {.
  importc: "(size_t*)pcre2_get_ovector_pointer", nodecl.}
{.pop.}

type
  Matcher = object
    ## Per-thread matching state.
    context: ptr MatchContext
    stack: ptr JitStack
    data: ptr MatchData

  Shared = object
    sequences: string
    next: Atomic[int]
    counts: array[CountPatterns.len, int]
    replacedLength: int

proc initMatcher(): Matcher =
  result.context = matchContextCreate(nil)
  result.stack = jitStackCreate(JitStackSize, JitStackSize, nil)
  jitStackAssign(result.context, nil, cast[pointer](result.stack))
  result.data = matchDataCreate(16, nil)

proc close(m: Matcher) =
  matchContextFree(m.context)
  jitStackFree(m.stack)
  matchDataFree(m.data)

proc compilePattern(pattern: string): ptr Code =
  var
    errorCode: cint
    errorOffset: csize_t
  result = compileCode(cast[Sptr](pattern.cstring), ZeroTerminated, 0,
                       addr errorCode, addr errorOffset, nil)
  if result == nil or jitCompile(result, JitComplete) != 0:
    quit("cannot compile " & pattern, 1)

iterator matches(m: Matcher, pattern: string,
                 subject: string): tuple[first, last: int] =
  ## Bounds (start, end) of the successive matches of `pattern` in `subject`.
  let
    code = compilePattern(pattern)
    text = cast[Sptr](subject.cstring)
    ovector = ovectorPointer(m.data)
  var pos = 0
  while jitMatch(code, text, csize_t(subject.len), csize_t(pos), 0, m.data,
                 m.context) >= 0:
    let bounds = (first: int(ovector[0]), last: int(ovector[1]))
    pos = bounds.last
    yield bounds
  codeFree(code)

proc addSlice(dst: var string, src: string, first, last: int) =
  ## Appends `src[first ..< last]` without building a temporary string.
  let
    count = last - first
    start = dst.len
  if count > 0:
    dst.setLenUninit(start + count)
    copyMem(addr dst[start], unsafeAddr src[first], count)

proc replaceAll(m: Matcher, pattern, replacement, src: string,
                dst: var string) =
  dst.setLen(0)
  var pos = 0
  for (first, last) in m.matches(pattern, src):
    dst.addSlice(src, pos, first)
    dst.add(replacement)
    pos = last
  dst.addSlice(src, pos, src.len)

proc replaceChain(m: Matcher, sequences: string): int =
  ## Applies the replacements in turn and returns the final length.
  var
    current = sequences
    other = newStringOfCap(sequences.len)
  for (pattern, replacement) in Replacements:
    m.replaceAll(pattern, replacement, current, other)
    swap(current, other)
  current.len

proc worker(args: tuple[shared: ptr Shared, replaces: bool]) {.thread.} =
  let
    shared = args.shared
    matcher = initMatcher()
  if args.replaces:
    shared.replacedLength = matcher.replaceChain(shared.sequences)
  while true:
    let index = shared.next.fetchAdd(1)
    if index >= CountPatterns.len:
      break
    var count = 0
    for _ in matcher.matches(CountPatterns[index], shared.sequences):
      inc count
    shared.counts[index] = count
  matcher.close()

proc processorCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc main() =
  var shared: Shared
  var input = stdin.readAll()
  let inputLength = input.len
  block:
    let matcher = initMatcher()
    shared.sequences = newStringOfCap(inputLength)
    matcher.replaceAll(">.*\\n|\\n", "", input, shared.sequences)
    matcher.close()
  input = ""

  var threads = newSeq[Thread[tuple[shared: ptr Shared, replaces: bool]]](
    min(processorCount(), CountPatterns.len + 1))
  for i in 0 ..< threads.len:
    createThread(threads[i], worker, (addr shared, i == 0))
  joinThreads(threads)

  for i, pattern in CountPatterns:
    stdout.write(pattern, " ", $shared.counts[i], "\n")
  stdout.write("\n", $inputLength, "\n", $shared.sequences.len, "\n",
               $shared.replacedLength, "\n")

main()
