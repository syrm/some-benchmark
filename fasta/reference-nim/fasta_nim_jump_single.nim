# Benchmarks Game fasta, single thread: a port to Nim of the Tenor program examples/fasta/src, same
# algorithm (not a Benchmarks Game program): 12-lane LCG with the exact 12-step jump-ahead (5 steps
# of the 12 lanes per line of 60), a selection table (one load per nucleotide) and output buffers
# of 4096 lines. The multithreaded version is fasta_nim_jump.nim.

import std/[os, posix, strutils]

const
  IM = 139968'u32
  IA = 3877'u32
  IC = 29573'u32
  # Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^32 before the %).
  A12 = 2449'u32
  C12 = 133476'u32
  # Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
  INV_IA = 80941'u64
  Line = 60
  BufferLines = 4096
  RepeatTiles = 16
  Alu = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" &
    "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" &
    "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" &
    "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" &
    "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" &
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" &
    "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA"

type Table = array[IM.int, uint8]

proc writeAll(p: pointer, len: int) =
  var done = 0
  while done < len:
    let w = posix.write(1, cast[pointer](cast[int](p) + done), len - done)
    if w <= 0: quit(1)
    done += w

proc writeAll(s: string) =
  if s.len > 0: writeAll(unsafeAddr s[0], s.len)

proc prevSeed(s: uint32): uint32 =
  ## Previous LCG state: inverse of s -> (s * IA + IC) % IM.
  uint32((s.uint64 + (IM - IC).uint64) * INV_IA mod IM.uint64)

proc selectionTable(symbols: string, probabilities: openArray[float]): ref Table =
  ## Nucleotide selected for each generator output r: the first symbol whose cumulative
  ## probability exceeds r / IM (the last symbol if none does).
  new(result)
  var sum = probabilities[0]
  var j = 0
  for i in 0 ..< IM.int:
    let r = i.float / IM.float
    while j + 1 < symbols.len and r >= sum:
      inc j
      sum += probabilities[j]
    result[i] = symbols[j].uint8

proc repeat(header: string, count: int) =
  ## The ALU sequence repeated over count nucleotides, in lines of 60.
  writeAll(header)
  let periodBytes = Alu.len * (Line + 1)
  var tiled = newStringOfCap(periodBytes * RepeatTiles)
  for line in 0 ..< Alu.len:
    for c in 0 ..< Line: tiled.add Alu[(line * Line + c) mod Alu.len]
    tiled.add '\n'
  for t in 1 ..< RepeatTiles: tiled.add tiled[0 ..< periodBytes]
  let periods = count div (Alu.len * Line)
  for i in 0 ..< periods div RepeatTiles: writeAll(tiled)
  if periods mod RepeatTiles > 0: writeAll(addr tiled[0], periods mod RepeatTiles * periodBytes)
  let rest = count - periods * Alu.len * Line
  if rest > 0: writeAll(addr tiled[0], rest + rest div Line)
  if rest mod Line != 0: writeAll("\n")

var buffer: array[BufferLines * (Line + 1), uint8]

proc random(header: string, seed: uint32, count: int, table: ref Table): uint32 =
  ## count nucleotides drawn from table after generator state seed, in lines of 60; returns the
  ## state after the last one.
  writeAll(header)
  for l in 0 ..< BufferLines: buffer[l * (Line + 1) + Line] = uint8('\n')
  var s = seed
  let fullLines = count div Line
  if fullLines > 0:
    var lanes: array[12, uint32]
    lanes[11] = s
    for j in countdown(10, 0): lanes[j] = prevSeed(lanes[j + 1])
    var done = 0
    while done < fullLines:
      let batch = min(fullLines - done, BufferLines)
      for l in 0 ..< batch:
        let line = l * (Line + 1)
        for g in countup(0, Line - 1, 12):
          for k in 0 ..< 12:
            lanes[k] = (lanes[k] * A12 + C12) mod IM
            buffer[line + g + k] = table[lanes[k]]
      writeAll(addr buffer[0], batch * (Line + 1))
      done += batch
    s = lanes[11]
  let rem = count - fullLines * Line
  if rem > 0:
    for i in 0 ..< rem:
      s = (s * IA + IC) mod IM
      buffer[i] = table[s]
    buffer[rem] = uint8('\n')
    writeAll(addr buffer[0], rem + 1)
  s

let n = if paramCount() > 0: parseInt(paramStr(1)) else: 1000
repeat(">ONE Homo sapiens alu\n", n * 2)
let iub = selectionTable("acgtBDHKMNRSVWY",
  [0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02])
let seed = random(">TWO IUB ambiguity codes\n", 42, n * 3, iub)
let homo = selectionTable("acgt", [0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008])
discard random(">THREE Homo sapiens frequency\n", seed, n * 5, homo)
