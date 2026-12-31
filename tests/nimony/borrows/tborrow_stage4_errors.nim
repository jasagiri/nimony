{.feature: "lastViewRead".}
import std/[borrowregions, borrowtasks]

func sum(items: openArray[int]; acc: int): int {.nimcall.} =
  result = acc
  for x in items: result += x

proc pending(pool: BorrowPool; k: int) {.raises.} =
  var data = @[1, 2, 3, 4]
  var group = data.tryBorrowDisjoint([(0, k), (k, 4)])
  if group.status == regionsReady:
    var task = submitBorrowed(group.parts[0].readView(), pool, 0, sum, 1, true)
    group.parts[1][0] = 7
    group.parts[0][0] = 8
    data.add 9
    discard task.finishBorrowed()

try:
  let pool = newBorrowPool(1)
  pending(pool, 2)
except: discard
