import std/borrowtasks

proc captured() {.raises.} =
  var data = @[1'i32, 2'i32]
  let extra = 3'i32
  func combine(s: openArray[int32]; n: int32): int32 {.closure.} =
    s[0] + n + extra
  discard startBorrowed(data.toOpenArray(), 0'i32, combine, 1)

try: captured()
except: discard
