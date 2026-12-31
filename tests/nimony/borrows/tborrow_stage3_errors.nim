{.feature: "lastViewRead".}
import std/borrowtasks
import deps/[mindirectsources, mresultsources]

func total(items: openArray[int]; n: int): int {.nimcall.} =
  result = n
  for i in items: result += i

proc pending(first: bool) {.raises.} =
  var a = @[1, 2]
  var b = @[5, 6]
  var c = @[7, 8]
  let pick: Selector[int] = window[int]
  var task = startBorrowed(pick(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), first),
                           0, total, 1, true)
  a.add 9
  b.add 10
  c.add 11
  discard task.finishBorrowed()

try: pending(true)
except: discard
