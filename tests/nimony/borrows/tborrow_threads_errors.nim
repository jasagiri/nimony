import std/borrowtasks

func keep(): bool {.nimcall, raises.} = false

proc rejectCapture() {.raises.} =
  var items = @[1, 2]
  let extra = items.len
  func captured(s: openArray[int]): int {.closure.} =
    s[0] + extra
  discard runBorrowed(items.toOpenArray(), captured, keep)

try: rejectCapture()
except: discard
