# Adapted from the Programming-Language-Benchmarks program bench/algorithm/binarytrees/2.nim:
#   https://github.com/hanabi1224/Programming-Language-Benchmarks/blob/main/bench/algorithm/binarytrees/2.nim
# Licence: Revised BSD license (LICENSE file of that folder; Copyright (c) 2004-2008
# Brent Fulgham, 2005-2019 Isaac Gouy).
# The node type, bottomUpTree and check are the original ones: `ref object`s managed by
# Nim's own memory management, without any pool. Changes for this repository: this
# header; the short lived trees are shared among several threads (chunks taken from an
# atomic counter, BENCH_CPU or the number of processors), because the
# programs it is compared with are multithreaded. Every tree is built, checked and
# freed by a single thread.

import std/[atomics, cpuinfo, os, strutils, typedthreads]

const
  minDepth = 4
  maxDepths = 32

type Node {.acyclic.} = ref object
  le: Node
  ri: Node

type
  Depth = object
    depth, iterations, chunk: int
    next, checks: Atomic[int]

  Work = object
    count: int
    depths: array[maxDepths, Depth]

func bottomUpTree(depth: int): Node =
  if depth > 0:
    result = Node(le: bottomUpTree(depth-1), ri: bottomUpTree(depth-1))
  else:
    result = Node(le: nil, ri: nil)

func check(n: Node): int =
  result = 1
  if n.le != nil:
    result += n.le.check() + n.ri.check()

proc buildAndCheck(depth: int): int =
  ## The tree is freed when the procedure returns.
  let tree = bottomUpTree(depth)
  tree.check()

proc runDepths(work: ptr Work) {.thread.} =
  for i in 0 ..< work.count:
    template item: untyped = work.depths[i]
    var checks = 0
    while true:
      let first = item.next.fetchAdd(item.chunk, moRelaxed)
      if first >= item.iterations: break
      for _ in first ..< min(first + item.chunk, item.iterations):
        checks += buildAndCheck(item.depth)
    discard item.checks.fetchAdd(checks, moRelaxed)

proc threadCount(): int =
  result = try: parseInt(getEnv("BENCH_CPU"))
           except ValueError: 0
  if result <= 0: result = countProcessors()
  result = max(result, 1)

proc main() =
  let
    maxDepth =
      if paramCount() > 0:
        max(minDepth+2, paramStr(1).parseInt)
      else: 10
    threadsWanted = threadCount()

  block:
    let depth = maxDepth + 1
    echo "stretch tree of depth ", depth, "\t check: ", buildAndCheck(depth)

  var work: Work
  for d in countup(minDepth, maxDepth, 2):
    template item: untyped = work.depths[work.count]
    item.depth = d
    item.iterations = 1 shl (maxDepth - d + minDepth)
    item.chunk = max(item.iterations div (threadsWanted * 16), 1)
    inc work.count

  # The main thread builds the long lived tree while the others start on the
  # short lived ones, then joins them.
  var threads = newSeq[Thread[ptr Work]](threadsWanted - 1)
  for thread in threads.mitems:
    createThread(thread, runDepths, addr work)
  let longLivedTree = bottomUpTree(maxDepth)
  runDepths(addr work)
  joinThreads(threads)

  for i in 0 ..< work.count:
    echo work.depths[i].iterations, "\t trees of depth ", work.depths[i].depth,
         "\t check: ", work.depths[i].checks.load
  echo "long lived tree of depth ", maxDepth, "\t check: ", longLivedTree.check()

when isMainModule:
  main()
