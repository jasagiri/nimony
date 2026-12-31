import std/[assertions, borrowtasks]

func sum(chunk: openArray[int]; acc: int): int {.nimcall.} =
  result = acc
  for x in chunk: result += x

func count(chunk: openArray[char]; acc: int32): int32 {.nimcall.} =
  result = acc
  for x in chunk:
    if x == 'a': inc result

func product(chunk: openArray[float64]; acc: float64): float64 {.nimcall.} =
  result = acc
  for x in chunk: result = result * x

proc reuse() {.raises.} =
  let pool = newBorrowPool(1)
  doAssert pool.workerCount == 1
  var numbers = @[1, 2, 3, 4, 5]
  var letters = "aba"
  block:
    var a = submitBorrowed(numbers.toOpenArray(), pool, 10, sum, 2)
    doAssert a.waitBorrowed().value == 13
    # a and b are both parked on a one-thread pool before c finishes.
    var b = submitBorrowed(letters.toOpenArray(), pool, 0'i32, count, 1)
    doAssert b.waitBorrowed().value == 1'i32
    var c = submitOwned(@[2.0, 3.0, 4.0], pool, 1.0, product, 1)
    doAssert c.finishBorrowed().value == 24.0
    doAssert b.resumeBorrowed()
    doAssert b.waitBorrowed().processed == 2
    doAssert a.pollBorrowed().phase == taskPaused
    doAssert a.finishBorrowed().value == 25
    doAssert a.finishBorrowed().phase == taskCompleted
    doAssert b.finishBorrowed().value == 2'i32
    doAssert not c.cancelBorrowed()
  numbers.add 6
  letters.add 'a'
  var empty: seq[int] = @[]
  var t = submitOwned(empty, pool, 7, sum, 1, true)
  doAssert t.resumeBorrowed()
  doAssert t.waitBorrowed().phase == taskCompleted
  doAssert t.finishBorrowed().value == 7

proc many() {.raises.} =
  let pool = newBorrowPool(2)
  var tasks: seq[OwnedTask[int, int]] = @[]
  for i in 0 ..< 64:
    tasks.add submitOwned(@[i, i + 1, i + 2], pool, 0, sum, 1)
  for i in 0 ..< tasks.len:
    let state = tasks[i].waitBorrowed()
    doAssert state.phase == taskPaused and state.value == i
  for i in 0 ..< tasks.len:
    if i mod 3 == 0:
      doAssert tasks[i].cancelBorrowed()
      doAssert not tasks[i].resumeBorrowed()
    else:
      doAssert tasks[i].resumeBorrowed()
  for i in 0 ..< tasks.len:
    let final = tasks[i].finishBorrowed()
    if i mod 3 == 0:
      doAssert final.phase == taskCancelled and final.processed == 1
    else:
      doAssert final.phase == taskCompleted and final.value == 3 * i + 3

proc stoppedOwner(): OwnedTask[int, int] {.raises.} =
  # A task handle may outlive the pool, even without explicit shutdown.
  let pool = newBorrowPool(1)
  result = submitOwned(@[7, 8], pool, 2, sum, 1)
  doAssert result.waitBorrowed().value == 9

proc stoppedBorrow(source: openArray[int]): BorrowTask[int, int] {.raises.} =
  let pool = newBorrowPool(1)
  result = submitBorrowed(source, pool, 3, sum, 1, true)

proc shutdownAndCancel() {.raises.} =
  var owner = stoppedOwner()
  doAssert owner.pollBorrowed().phase == taskCancelled
  doAssert not owner.resumeBorrowed()
  doAssert owner.finishBorrowed().value == 9
  var data = @[1, 2, 3]
  block:
    var child = stoppedBorrow(data.toOpenArray())
    doAssert child.waitBorrowed().phase == taskCancelled
    doAssert child.finishBorrowed().value == 3
  data.add 4

  let pool = newBorrowPool(2)
  var done = submitOwned(@[3], pool, 1, sum, 1)
  doAssert done.waitBorrowed().phase == taskCompleted
  for i in 0 ..< 64:
    var racing = submitBorrowed(data.toOpenArray(), pool, 0, sum, 4)
    let accepted = racing.cancelBorrowed()
    let final = racing.finishBorrowed()
    if accepted: doAssert final.phase == taskCancelled
    else: doAssert final.phase == taskCompleted
    doAssert (final.value == 0 and final.processed == 0) or
      (final.value == 10 and final.processed == 4)
  var jobs: seq[OwnedTask[int, int]] = @[]
  for i in 0 ..< 64:
    jobs.add submitOwned(@[i, i], pool, 0, sum, 1, true)
  for i in 0 ..< jobs.len:
    doAssert jobs[i].resumeBorrowed()
    if i mod 2 == 0: doAssert jobs[i].cancelBorrowed()
  pool.shutdown()
  pool.shutdown()
  doAssert pool.workerCount == 0
  doAssert done.finishBorrowed().phase == taskCompleted
  doAssert done.finishBorrowed().value == 4
  for i in 0 ..< jobs.len:
    doAssert not jobs[i].resumeBorrowed()
    doAssert not jobs[i].cancelBorrowed()
    let final = jobs[i].finishBorrowed()
    doAssert final.phase == taskCancelled
    doAssert final.processed <= 1
    doAssert final.value == i * final.processed
  var rejected = false
  try:
    discard submitOwned(@[0], pool, 0, sum, 1)
  except ErrorCode as e:
    rejected = e == ValueError
  doAssert rejected

proc cleanup() {.raises.} =
  var invalid = false
  try:
    discard newBorrowPool(0)
  except ErrorCode as e: invalid = e == ValueError
  doAssert invalid
  let pool = newBorrowPool(1)
  var input = @[1, 2]
  var caught = 0
  try:
    discard submitBorrowed(input.toOpenArray(), pool, 0, sum, 0)
  except ErrorCode as e:
    doAssert e == ValueError
    inc caught
  try:
    let task = submitBorrowed(input.toOpenArray(), pool, 0, sum, 1)
    doAssert task.waitBorrowed().processed == 1
    raise IOError
  except ErrorCode as e:
    doAssert e == IOError
    inc caught
  input.add 3
  for i in 0 ..< 32:
    # Leave without a join at different stages of queue processing.
    let task = submitBorrowed(input.toOpenArray(), pool, 0, sum, 1)
    discard task.pollBorrowed()
  input.add 4
  block:
    var task = submitBorrowed(input.toOpenArray(), pool, 0, sum, high(int))
    doAssert task.finishBorrowed().value == 10
  doAssert caught == 2
  doAssert pool.workerCount == 1

try:
  reuse()
  many()
  shutdownAndCancel()
  cleanup()
except:
  doAssert false
