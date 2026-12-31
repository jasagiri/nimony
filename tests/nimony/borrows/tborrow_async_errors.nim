{.feature: "lastViewRead".}
import std/borrowtasks

func add(s: openArray[int]; n: int): int {.nimcall.} = n + s.len

proc active() {.raises.} =
  var a = @[1, 2]
  var task = startBorrowed(a.toOpenArray(), 0, add, 1, true)
  a.add 3
  discard task.finishBorrowed()

proc escape(): BorrowTask[int, int] {.raises.} =
  var a = @[1, 2]
  result = startBorrowed(a.toOpenArray(), 0, add, 1)

proc early() {.raises.} =
  var a = @[1, 2]
  let task = startBorrowed(a.toOpenArray(), 0, add, 1, true)
  discard task.pollBorrowed()
  a[0] = 42

try:
  active()
  discard escape()
  early()
except: discard
