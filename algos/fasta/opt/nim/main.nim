# fasta, optimized table (see algos/OPT.md): the single-thread algorithm, one linear congruential
# generator stepped once per nucleotide, with the linear search of the single program in the
# cumulative probabilities done at compile time (const, evaluated by the compiler) for each of the
# 139968 values of the generator: a lookup table per alphabet, indexed by the generator state. The
# lines of 60 are written one by one to stdout (a File, buffered by the C library).

import std/[os, strutils]

const
  IM = 139968'u32
  IA = 3877'u32
  IC = 29573'u32
  LINE = 60
  ALU = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" &
    "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" &
    "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" &
    "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" &
    "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" &
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" &
    "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA"

proc lookup(symbols: string, probabilities: openArray[float64]): array[IM, char] =
  ## The nucleotide of every generator state s, chosen as the single program does with
  ## r = s / IM: the first symbol whose cumulative probability exceeds r (the last one otherwise);
  ## the search resumes where it stopped for s - 1, since r grows with s: the same symbol, in
  ## fewer steps.
  var cumulative = newSeq[float64](probabilities.len)
  var sum = 0.0
  for i, p in probabilities:
    sum += p
    cumulative[i] = sum
  let k = symbols.len
  var j = 0
  for s in 0'u32 ..< IM:
    let r = float64(s) / float64(IM)
    while j < k - 1 and r >= cumulative[j]:
      inc j
    result[s] = symbols[j]

const
  IUB = lookup("acgtBDHKMNRSVWY",
    [0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02])
  HOMO = lookup("acgt", [0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008])

var seed = 42'u32

proc repeat(header: string, count: int) =
  stdout.write(header)
  var line: array[LINE + 1, char]
  var pos = 0
  var left = count
  while left > 0:
    let n = min(left, LINE)
    for i in 0 ..< n:
      line[i] = ALU[pos]
      pos = if pos + 1 == ALU.len: 0 else: pos + 1
    line[n] = '\n'
    discard stdout.writeBuffer(addr line[0], n + 1)
    left -= n

proc random(header: string, table: array[IM, char], count: int) =
  stdout.write(header)
  var line: array[LINE + 1, char]
  var left = count
  while left > 0:
    let n = min(left, LINE)
    for i in 0 ..< n:
      seed = (seed * IA + IC) mod IM
      line[i] = table[seed]
    line[n] = '\n'
    discard stdout.writeBuffer(addr line[0], n + 1)
    left -= n

let n = if paramCount() > 0: parseInt(paramStr(1)) else: 1000
repeat(">ONE Homo sapiens alu\n", n * 2)
random(">TWO IUB ambiguity codes\n", IUB, n * 3)
random(">THREE Homo sapiens frequency\n", HOMO, n * 5)
stdout.flushFile()
