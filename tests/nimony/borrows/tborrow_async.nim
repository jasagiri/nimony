import std/[borrowtasks, assertions]

func sum(s: openArray[int]; n: int): int {.nimcall.} =
  result = n
  for i in s: result += i

proc run() {.raises.} =
  var data = @[1, 2, 3, 4, 5]
  block:
    var task = startBorrowed(data.toOpenArray(), 0, sum, 2, true)
    doAssert task.pollBorrowed().phase == taskPaused
    doAssert task.resumeBorrowed()
    let first = task.waitBorrowed()
    doAssert first.value == 3 and first.processed == 2
    doAssert task.resumeBorrowed()
    let second = task.waitBorrowed()
    doAssert second.value == 10 and second.processed == 4
    let last = task.finishBorrowed()
    doAssert last.phase == taskCompleted and last.value == 15
    doAssert task.finishBorrowed().value == 15
    doAssert not task.resumeBorrowed()
    doAssert not task.cancelBorrowed()
  data.add 6
  doAssert data.len == 6

try: run()
except: doAssert false

proc make(): OwnedTask[int, int] {.raises.} =
  var a = @[5, 6, 7]
  result = startOwned(a, 10, sum, 1, true)

proc owned() {.raises.} =
  var handle = make()
  doAssert handle.resumeBorrowed()
  doAssert handle.waitBorrowed().value == 15
  doAssert handle.finishBorrowed().value == 28

try: owned()
except: doAssert false

func count(s: openArray[char]; n: int32): int32 {.nimcall.} =
  result = n
  for ch in s:
    if ch == 'a': inc result

func product(s: openArray[float64]; x: float64): float64 {.nimcall.} =
  result = x
  for value in s: result = result * value

proc parallel() {.raises.} =
  var text = "aba"
  var data = @[2.0, 3.0, 4.0]
  block:
    var a = startBorrowed(text.toOpenArray(), 0'i32, count, 1)
    var b = startBorrowed(data.toOpenArray(), 1.0, product, high(int))
    doAssert b.waitBorrowed().value == 24.0
    doAssert a.waitBorrowed().value == 1'i32
    doAssert a.finishBorrowed().value == 2'i32
    doAssert b.finishBorrowed().processed == 3
  text.add 'a'
  data.add 5.0
  doAssert text.len == 4 and data.len == 4

proc cancel() {.raises.} =
  var data = @[10, 20, 30]
  block:
    var task = startBorrowed(data.toOpenArray(), 0, sum, 1, true)
    doAssert task.cancelBorrowed()
    doAssert not task.cancelBorrowed()
    doAssert not task.resumeBorrowed()
    doAssert task.waitBorrowed().phase == taskCancelled
    doAssert task.finishBorrowed().processed == 0
  block:
    var task = startBorrowed(data.toOpenArray(), 0, sum, 1)
    doAssert task.waitBorrowed().value == 10
    doAssert task.cancelBorrowed()
    let stopped = task.finishBorrowed()
    doAssert stopped.phase == taskCancelled and stopped.processed == 1
  for i in 0 ..< 32:
    var task = startBorrowed(data.toOpenArray(), 0, sum, 3)
    let won = task.cancelBorrowed()
    let status = task.finishBorrowed()
    if won: doAssert status.phase == taskCancelled
    else: doAssert status.phase == taskCompleted
    doAssert (status.processed == 0 and status.value == 0) or
      (status.processed == 3 and status.value == 60)
  data.add 40

proc cleanup() {.raises.} =
  var data = @[7, 8, 9]
  block:
    let task = startBorrowed(data.toOpenArray(), 0, sum, 1, true)
    doAssert task.pollBorrowed().processed == 0
  data.add 10
  var caught = false
  try:
    let task = startBorrowed(data.toOpenArray(), 0, sum, 1)
    doAssert task.waitBorrowed().processed == 1
    raise IOError
  except:
    caught = true
  doAssert caught
  data.add 11
  var empty: seq[int] = @[]
  var task = startOwned(empty, 12, sum, 2)
  let status = task.finishBorrowed()
  doAssert status.value == 12 and status.processed == 0
  doAssert status.phase == taskCompleted

try:
  parallel()
  cancel()
  cleanup()
except: doAssert false
