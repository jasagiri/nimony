import std/borrowtasks

func sum(s: openArray[int]; n: int): int {.nimcall.} = n + s.len

proc paused(pool: BorrowPool) {.raises.} =
  var data = @[1, 2]
  var job = submitBorrowed(data.toOpenArray(), pool, 0, sum, 1, true)
  data.add 3
  discard job.finishBorrowed()

proc escape(pool: BorrowPool): BorrowTask[int, int] {.raises.} =
  var data = @[1, 2]
  result = submitBorrowed(data.toOpenArray(), pool, 0, sum, 1)

proc alreadyJoined(pool: BorrowPool) {.raises.} =
  var data = @[1, 2]
  var job = submitBorrowed(data.toOpenArray(), pool, 0, sum, 1)
  discard job.finishBorrowed()
  data[0] = 9

proc stopped(pool: BorrowPool) {.raises.} =
  var data = @[1, 2]
  let job = submitBorrowed(data.toOpenArray(), pool, 0, sum, 1)
  pool.shutdown()
  data.add 3
  discard job.pollBorrowed()

try:
  let pool = newBorrowPool(1)
  paused(pool)
  discard escape(pool)
  alreadyJoined(pool)
  stopped(pool)
except: discard
