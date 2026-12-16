# regexredux, écosystème, eco-multi (SPEC.md, annex A.11), with the Nimble package regex
# (nim-regex, SPEC.md §6.4; default options), each pattern compiled at run time where it is used
# (re2 on a run-time string, never on a static one): the eco-single algorithm, whose ten tasks
# (task 0: the five IUB replacements one after the other; tasks 1 to 9: the nine variant counts)
# are split into T = BENCH_CPU (default: the logical processors) static contiguous blocks, tasks
# 10*t/T to 10*(t+1)/T - 1 on thread t (std/typedthreads: createThread once, then joinThreads).
# Reading and cleaning the input (">.*\n|\n" replaced by nothing), and the output, stay on the
# main thread.

import std/[cpuinfo, os, typedthreads]
from std/strutils import parseInt
import regex

const Variants = [
  "agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
  "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
  "agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct"]
const Iub = [
  ("tHa[Nt]", "<4>"), ("aND|caN|Ha[DS]|WaS", "<3>"), ("a[NSt]|BY", "<2>"),
  ("<[^>]*>", "|"), (r"\|[^|][^|]*\|", "-")]

proc countMatches(pattern, s: string): int =
  for bounds in s.findAllBounds(re2(pattern)):
    inc result

proc substitute(pattern, replacement, s: string): string =
  s.replace(re2(pattern), replacement)

# Task 0: the length after the five IUB replacements; task i (1 to 9): the matches of variant i - 1.
proc runTask(i: int, sequence: string): int =
  if i > 0:
    return countMatches(Variants[i - 1], sequence)
  # The first replacement reads the sequence itself: `var s = sequence` would copy it.
  var s = substitute(Iub[0][0], Iub[0][1], sequence)
  for k in 1 ..< Iub.len:
    s = substitute(Iub[k][0], Iub[k][1], s)
  result = s.len

type Job = object
  sequence: ptr string
  results: ptr array[10, int]
  first, last: int

# Tasks first to last - 1, on their own thread.
proc run(job: Job) {.thread.} =
  for i in job.first ..< job.last:
    job.results[i] = runTask(i, job.sequence[])

# BENCH_CPU when it holds a positive integer, else the logical processors.
proc threadCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU")) except ValueError: 0
  if result <= 0: result = max(1, countProcessors())

let input = stdin.readAll()
let sequence = substitute(">.*\n|\n", "", input)
var results: array[10, int]
let nt = threadCount()
var workers = newSeq[Thread[Job]](nt)
for t in 0 ..< nt:
  createThread(workers[t], run, Job(sequence: addr sequence, results: addr results,
    first: 10 * t div nt, last: 10 * (t + 1) div nt))
joinThreads(workers)
var output = ""
for i in 1 ..< 10: output.add(Variants[i - 1] & " " & $results[i] & "\n")
output.add("\n" & $input.len & "\n" & $sequence.len & "\n" & $results[0] & "\n")
stdout.write(output)
