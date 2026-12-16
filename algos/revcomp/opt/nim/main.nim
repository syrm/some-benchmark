# reverse-complement, opt table (SPEC.md §5.4, annex A.12): the single program's algorithm and
# structure (the whole input read into one string by readAll, each sequence compacted in place
# after its header line, one COMP lookup per nucleotide read from the end, each sequence written in
# one write), with standard threads in a free split (family 1) and processing overlapped with the
# splitting into lines, which opt allows: once a sequence is complete, a thread fills and writes
# it, with its header, while the main thread compacts the next one; each such thread is joined
# before the next starts, so the output keeps the input's order. The output lines of a sequence
# are split into contiguous runs, one per thread, the calling thread taking the last. At most
# BENCH_CPU threads: T-1 fill a sequence while the main thread compacts the next, T fill the last
# one; with one, everything runs in turn on the main thread.

import std/[cpuinfo, os, strutils, typedthreads]

const LINE = 60

var comp: array[256, char]

# Output lines first..last-1 of the reverse complement of dna.
proc fill(dna: openArray[char], output: var openArray[char], first, last: int) =
  let n = dna.len
  for l in first ..< last:
    let stop = min(LINE * (l + 1), n)
    for i in LINE * l ..< stop:
      output[i + l] = comp[ord(dna[n - 1 - i])]
    output[stop + l] = '\n'

type
  Job = object
    input, output: ptr string # the sequence is input[start ..< stop]
    start, stop, first, last: int
  Task = object # a complete sequence: its header line input[header ..< start], then input[start ..< stop]
    input: ptr string
    header, start, stop, nt: int

proc run(job: Job) {.thread.} =
  fill(job.input[].toOpenArray(job.start, job.stop - 1), job.output[], job.first, job.last)

# BENCH_CPU when it holds a positive integer, else the number of logical processors.
proc threads(): int =
  result = try: parseInt(getEnv("BENCH_CPU")) except ValueError: 0
  if result <= 0: result = max(countProcessors(), 1)

# Writes the header line, then the reverse complement of the sequence filled by task.nt threads,
# the calling one included.
proc flush(task: Task) =
  let nt = task.nt
  let lines = (task.stop - task.start + LINE - 1) div LINE
  var output = newStringUninit(task.stop - task.start + lines)
  var helpers = newSeq[Thread[Job]](nt - 1)
  for t in 0 ..< nt:
    let job = Job(input: task.input, output: addr output, start: task.start, stop: task.stop,
      first: lines * t div nt, last: lines * (t + 1) div nt)
    if t + 1 < nt: createThread(helpers[t], run, job)
    else: run(job)
  joinThreads(helpers)
  stdout.write(task.input[][task.header ..< task.start])
  stdout.write(output)

proc writeSeq(task: Task) {.thread.} =
  flush(task)

proc main() =
  let nt = threads()
  const Nucleotides = "ACBDGHKMNSRUTWVYacbdghkmnsrutwvy"
  const Complements = "TGVHCDMKNSYAAWBRTGVHCDMKNSYAAWBR"
  for i in 0 ..< 256: comp[i] = chr(i)
  for i in 0 ..< Nucleotides.len: comp[ord(Nucleotides[i])] = Complements[i]
  var input = stdin.readAll()
  # The current sequence: its header line in input[header ..< start], compacted in
  # input[start ..< stop]; header < 0 before the first header line.
  var header = -1
  var start, stop, pos = 0
  # The thread that fills and writes the previous sequence, while writing.
  var writer: Thread[Task]
  var writing = false
  while pos < input.len:
    var eol = input.find('\n', pos)
    if eol < 0: eol = input.len
    let next = min(eol + 1, input.len)
    if input[pos] == '>':
      if header >= 0:
        if writing: joinThread(writer)
        writing = nt > 1
        let task = Task(input: addr input, header: header, start: start, stop: stop, nt: max(nt - 1, 1))
        if writing: createThread(writer, writeSeq, task)
        else: flush(task)
      header = pos
      start = next
      stop = next
    elif header >= 0:
      moveMem(addr input[stop], addr input[pos], eol - pos)
      stop += eol - pos
    pos = next
  if writing: joinThread(writer)
  if header >= 0: flush(Task(input: addr input, header: header, start: start, stop: stop, nt: nt))
  stdout.flushFile()

main()
