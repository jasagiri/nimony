import std/borrowtasks

func failing(s: openArray[int32]; n: int32): int32 {.nimcall, raises.} =
  raise IOError

proc invalid() {.raises.} =
  let pool = newBorrowPool(1)
  var data = @[1'i32, 2'i32]
  let extra = 1'i32
  func capture(s: openArray[int32]; n: int32): int32 {.closure.} =
    n + s[0] + extra
  discard submitBorrowed(data.toOpenArray(), pool, 0'i32, capture, 1)
  discard submitOwned(data, pool, 0'i32, failing, 1)

try: invalid()
except: discard
