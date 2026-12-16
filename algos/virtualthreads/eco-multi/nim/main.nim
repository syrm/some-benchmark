# virtualthreads, écosystème eco-multi (SPEC.md, annexe A.15), with std/asyncdispatch (standard
# library, level 1 of §6.2): one event loop on the main thread. Main calls the {.async.} procedure
# worker n times, so the n tasks are alive together; task i awaits a common Future[void], the
# latch, then adds i to the shared sum. Once the n tasks are started, main completes the latch once
# and waits for them with waitFor all(tasks). The dispatcher runs every task on this thread: the
# program does not read BENCH_CPU.
import std/[asyncdispatch, os, strutils]

var sum = 0 # the loop runs one task at a time: a plain variable is enough

proc worker(latch: Future[void], i: int) {.async.} =
  # asyncfutures appends to the latch's callback list by walking it from its head: O(i) here.
  await latch
  sum += i

proc main() =
  let n = if paramCount() > 0: parseInt(paramStr(1)) else: 1_000_000
  # A completed future schedules its callbacks on the dispatcher only once the dispatcher exists:
  # without it, completing the latch would run every task on the spot, outside the event loop.
  discard getGlobalDispatcher()
  let latch = newFuture[void]("latch")
  var tasks = newSeqOfCap[Future[void]](n)
  for i in 0 ..< n:
    tasks.add worker(latch, i)
  latch.complete()
  waitFor all(tasks)
  echo "virtual threads: ", n, ", sum: ", sum

main()
