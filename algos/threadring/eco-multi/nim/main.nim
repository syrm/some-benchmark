# threadring, écosystème eco-multi (SPEC.md, annexe A.14), with std/asyncdispatch, the standard
# library (SPEC.md §6.4 names no library for Nim): 503 tasks (async procs), numbered 1 to 503, linked
# in a ring by 503 FutureStream of std/asyncstreams, unbounded but never holding more than the one
# token of the ring. Task i reads stream i and writes token - 1 into stream i + 1, the last task into
# the first stream; the task that reads 0 signals its number and ends. main writes n into the first
# stream and prints the signaled number. The default dispatcher runs every task on the main thread:
# the program does not read BENCH_CPU.
import std/[asyncdispatch, asyncstreams, os, strutils]

const Ring = 503

proc task(id: int, input, output: FutureStream[int], done: Future[int]) {.async.} =
  while true:
    let (_, token) = await input.read() # no stream is ever completed: read always has a token
    if token == 0:
      done.complete(id)
      return
    await output.write(token - 1)

proc main(n: int) {.async.} =
  var ring = newSeq[FutureStream[int]](Ring)
  for i in 0 ..< Ring:
    ring[i] = newFutureStream[int]()
  let done = newFuture[int]()
  for i in 0 ..< Ring:
    asyncCheck task(i + 1, ring[i], ring[(i + 1) mod Ring], done)
  await ring[0].write(n)
  let winner = await done
  echo winner

# Futures hand their callbacks to the dispatcher only once it exists; before, each pass would call
# the next task directly, n calls deep.
discard getGlobalDispatcher()
let n = if paramCount() > 0: parseInt(paramStr(1)) else: 5000000
waitFor main(n)
