import std/borrowtasks

func read(s: openArray[int32]; n: int32): int32 {.nimcall.} = n + s[0]

proc copyPool() {.raises.} =
  let pool = newBorrowPool(1)
  let other = pool
  other.shutdown()
  pool.shutdown()

proc copyTask() {.raises.} =
  let pool = newBorrowPool(1)
  var a = submitOwned(@[1'i32], pool, 0'i32, read, 1)
  var b = a
  discard b.finishBorrowed()
  discard a.finishBorrowed()

try:
  copyPool()
  copyTask()
except: discard
