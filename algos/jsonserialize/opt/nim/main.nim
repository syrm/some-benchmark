# jsonserialize, table opt (SPEC.md §5.4 and annex A.6), Nim, no library. The single's algorithm,
# one round after the other: 10 times, builds the document of n records (generator from state 42)
# as a tree of `ref object` nodes allocated one by one (the default memory management, ORC;
# objects: seq of (key, node) pairs in insertion order, arrays: seq of nodes, every seq born
# empty), writes it with the hand-written recursive serializer into a string born empty (strings
# escaped by hand, numbers through `$`), then drops the tree. Prints the bytes of the 10 texts and
# the CRC-32 (IEEE, hand-written on a 256-entry table) of the last one.
# Features of §5.4. Family 1, inside each round, with BENCH_CPU threads of std/typedthreads and
# contiguous blocks of records: the generator runs on the main thread, in order, and keeps its
# draws (as fasta's multi does); each thread builds one block of records from them, appended in
# order to the records array. The serializer splits an array of at least ParMin elements into
# blocks, each written by its own thread into its own string, appended in order to the text. The
# records are freed by the threads in the blocks they were built in. The threads reach the tree
# through pointers only, and no two threads touch a node at the same time. Family 7: the node type
# is {.acyclic.} (a tree has no cycle), so ORC never takes a node as a cycle candidate, whose lists
# are per thread.
# Not verified: written without a Nim toolchain.
import std/[cpuinfo, os, strutils, typedthreads]

const ParMin = 256 # the smallest array whose elements are written and freed by several threads

type
  Kind = enum
    kBool, kInt, kFloat, kString, kArray, kObject

  # A node, allocated one by one.
  Node {.acyclic.} = ref object
    case kind: Kind
    of kBool: b: bool
    of kInt: i: int64
    of kFloat: f: float64
    of kString: s: string
    of kArray: elems: seq[Node]
    of kObject: members: seq[(string, Node)] # insertion order, no hash table

  # state = state × 6364136223846793005 + 1442695040888963407 (mod 2^64), r = state >> 33.
  Gen = object
    state: uint64

  # The draws of a block of records, taken in order.
  Draws = object
    d: ptr seq[uint32]
    k: int

  BuildJob = object
    draws: ptr seq[uint32]
    start: int # the first draw of the block
    first, last: int # its records
    part: ptr seq[Node]

  WriteJob = object
    elems: ptr seq[Node]
    first, last: int
    output: ptr string

  FreeJob = object
    elems: ptr seq[Node]
    first, last: int

proc lo(j, t, len: int): int =
  # Block j of the t contiguous blocks of 0 ..< len: lo(j) ..< lo(j + 1).
  j * len div t

proc next(g: var Gen): uint64 =
  g.state = g.state * 6364136223846793005'u64 + 1442695040888963407'u64
  g.state shr 33

proc drawRecord(g: var Gen, output: var seq[uint32]) =
  # The draws of one record, in writing order: active, big, name and the 4 scores, the count of
  # tags, then the tags. r < 2^31 fits in a uint32.
  for k in 0 ..< 7:
    output.add(uint32(g.next()))
  let count = g.next()
  output.add(uint32(count))
  for k in 0 ..< int(count mod 4):
    output.add(uint32(g.next()))

proc next(src: var Draws): uint64 =
  result = uint64(src.d[][src.k])
  inc src.k

proc record(src: var Draws, i: int): Node =
  # Record i, members in alphabetical order, as in the single.
  result = Node(kind: kObject)
  result.members.add(("active", Node(kind: kBool, b: src.next() mod 2 == 0)))
  result.members.add(("big", Node(kind: kInt, i: int64(src.next() mod 1000000007) * 1000)))
  result.members.add(("id", Node(kind: kInt, i: int64(i))))
  result.members.add(("name", Node(kind: kString, s: "user-" & $(src.next() mod 1000000))))
  let depth = Node(kind: kObject)
  depth.members.add(("value", Node(kind: kInt, i: int64(i mod 1000))))
  let nested = Node(kind: kObject)
  nested.members.add(("depth", depth))
  result.members.add(("nested", nested))
  let note = if i mod 16 == 0: "line\n\"quoted\"\\end" else: "note " & $i
  result.members.add(("note", Node(kind: kString, s: note)))
  let scores = Node(kind: kArray)
  for k in 0 ..< 4:
    scores.elems.add(Node(kind: kFloat, f: float64(2 * (src.next() mod 200000) + 1) / 4.0))
  result.members.add(("scores", scores))
  let count = int(src.next() mod 4)
  let tags = Node(kind: kArray)
  for k in 0 ..< count:
    tags.elems.add(Node(kind: kString, s: "t" & $(src.next() mod 50)))
  result.members.add(("tags", tags))

proc buildBlock(job: BuildJob) {.thread.} =
  var src = Draws(d: job.draws, k: job.start)
  for i in job.first ..< job.last:
    job.part[].add(src.record(i))

proc build(n, t: int): Node =
  var g = Gen(state: 42)
  var draws: seq[uint32]
  var starts = newSeq[int](t + 1) # the first draw of each block, then the end
  for j in 0 ..< t:
    starts[j] = draws.len
    for i in lo(j, t, n) ..< lo(j + 1, t, n):
      g.drawRecord(draws)
  starts[t] = draws.len
  var parts = newSeq[seq[Node]](t)
  var threads = newSeq[Thread[BuildJob]](t)
  for j in 0 ..< t:
    createThread(threads[j], buildBlock, BuildJob(draws: addr draws, start: starts[j],
      first: lo(j, t, n), last: lo(j + 1, t, n), part: addr parts[j]))
  joinThreads(threads)
  let records = Node(kind: kArray)
  for j in 0 ..< t:
    for k in 0 ..< parts[j].len:
      records.elems.add(move(parts[j][k]))
  result = Node(kind: kObject)
  result.members.add(("count", Node(kind: kInt, i: int64(n))))
  result.members.add(("records", records))

const Hex = "0123456789abcdef"

proc jsonString(output: var string, s: string) =
  # \" \\ \n \r \t, \u00xx for the other bytes under 0x20, the rest as is.
  output.add('"')
  for c in s:
    case c
    of '"': output.add("\\\"")
    of '\\': output.add("\\\\")
    of '\n': output.add("\\n")
    of '\r': output.add("\\r")
    of '\t': output.add("\\t")
    of '\0' .. '\x08', '\x0B', '\x0C', '\x0E' .. '\x1F':
      output.add("\\u00")
      output.add(Hex[ord(c) shr 4])
      output.add(Hex[ord(c) and 15])
    else: output.add(c)
  output.add('"')

proc serialize(output: var string, n: Node) =
  # The single's serializer. `$` of a float: the shortest text that reads back the same double,
  # never an exponent here.
  case n.kind
  of kBool: output.add(if n.b: "true" else: "false")
  of kInt: output.add($n.i)
  of kFloat: output.add($n.f)
  of kString: output.jsonString(n.s)
  of kArray:
    output.add('[')
    for k in 0 ..< n.elems.len:
      if k > 0: output.add(',')
      output.serialize(n.elems[k])
    output.add(']')
  of kObject:
    output.add('{')
    for k in 0 ..< n.members.len:
      if k > 0: output.add(',')
      output.jsonString(n.members[k][0])
      output.add(':')
      output.serialize(n.members[k][1])
    output.add('}')

proc writeBlock(job: WriteJob) {.thread.} =
  for k in job.first ..< job.last:
    if k > 0: job.output[].add(',')
    job.output[].serialize(job.elems[][k])

proc writeTree(output: var string, n: Node, t: int) =
  # The single's serializer; with t > 1, the elements of a large array are split into t
  # contiguous blocks, each written by its own thread into its own string, appended in order.
  case n.kind
  of kArray:
    output.add('[')
    if t > 1 and n.elems.len >= ParMin:
      var parts = newSeq[string](t)
      var threads = newSeq[Thread[WriteJob]](t)
      for j in 0 ..< t:
        createThread(threads[j], writeBlock, WriteJob(elems: addr n.elems,
          first: lo(j, t, n.elems.len), last: lo(j + 1, t, n.elems.len), output: addr parts[j]))
      joinThreads(threads)
      for j in 0 ..< t:
        output.add(parts[j])
    else:
      for k in 0 ..< n.elems.len:
        if k > 0: output.add(',')
        output.writeTree(n.elems[k], t)
    output.add(']')
  of kObject:
    output.add('{')
    for k in 0 ..< n.members.len:
      if k > 0: output.add(',')
      output.jsonString(n.members[k][0])
      output.add(':')
      output.writeTree(n.members[k][1], t)
    output.add('}')
  else: output.serialize(n)

proc freeBlock(job: FreeJob) {.thread.} =
  for k in job.first ..< job.last:
    job.elems[][k] = nil # the last reference: frees the record

proc release(n: Node, t: int) =
  # With t > 1, the elements of a large array are freed by t threads, in the contiguous blocks of
  # build, so that each thread frees what one thread allocated; the rest of the tree goes with
  # its root.
  case n.kind
  of kArray:
    if t > 1 and n.elems.len >= ParMin:
      var threads = newSeq[Thread[FreeJob]](t)
      for j in 0 ..< t:
        createThread(threads[j], freeBlock, FreeJob(elems: addr n.elems,
          first: lo(j, t, n.elems.len), last: lo(j + 1, t, n.elems.len)))
      joinThreads(threads)
  of kObject:
    for k in 0 ..< n.members.len:
      release(n.members[k][1], t)
  else: discard

proc crc32(text: string): uint32 =
  # CRC-32 (IEEE): the table of the reflected polynomial 0xEDB88320, then one step per byte.
  var table: array[256, uint32]
  for k in 0 ..< 256:
    var c = uint32(k)
    for j in 0 ..< 8:
      c = if (c and 1) != 0: 0xEDB88320'u32 xor (c shr 1) else: c shr 1
    table[k] = c
  var crc = 0xFFFFFFFF'u32
  for o in text:
    crc = table[int((crc xor uint32(ord(o))) and 0xFF)] xor (crc shr 8)
  crc xor 0xFFFFFFFF'u32

proc threadCount(): int =
  # BENCH_CPU when it holds a positive number, else the processors available.
  result = try: parseInt(getEnv("BENCH_CPU")) except ValueError: 0
  if result <= 0: result = max(1, countProcessors())

proc main() =
  let n = if paramCount() > 0: parseInt(paramStr(1)) else: 1000
  let t = threadCount()
  var bytes = 0
  var last = ""
  for r in 0 ..< 10:
    let tree = build(n, t)
    var text = ""
    text.writeTree(tree, t)
    bytes += text.len
    last = move(text)
    release(tree, t)
  echo "bytes=", bytes, " crc32=", crc32(last)

main()
