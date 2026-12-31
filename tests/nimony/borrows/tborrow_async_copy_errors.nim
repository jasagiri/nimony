import std/borrowtasks

func add(s: openArray[int32]; n: int32): int32 {.nimcall.} = n

proc copy() {.raises.} =
  var a = @[1'i32, 2'i32]
  var original = startBorrowed(a.toOpenArray(), 0'i32, add, 1)
  var other = original
  discard other.finishBorrowed()
  discard original.finishBorrowed()

try: copy()
except: discard
