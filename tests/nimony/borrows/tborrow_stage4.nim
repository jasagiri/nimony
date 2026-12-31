{.feature: "lastViewRead".}
import std/[assertions, borrowregions, borrowtasks]

func sum(items: openArray[int]; acc: int): int {.nimcall.} =
  result = acc
  for x in items: result += x

proc readParts(pool: BorrowPool; a, b: int) {.raises.} =
  var data = @[1, 2, 3, 4]
  block:
    var group = data.tryBorrowDisjoint([(0, a), (b, 4)])
    if group.status == regionsReady:
      block:
        var left = submitBorrowed(group.parts[0].readView(), pool, 0, sum, 1)
        doAssert left.waitBorrowed().value == 1
        group.parts[1][0] = 10
        var right = submitBorrowed(group.parts[1].readView(), pool, 0, sum, 1)
        doAssert right.finishBorrowed().value == 14
        doAssert left.finishBorrowed().value == 3
      group.parts[0][0] = 7
    else:
      doAssert group.status == overlappingRegions
      doAssert group.parts[0].len == 0 and group.parts[1].len == 0
  data.add 5
  if a <= b:
    doAssert data == @[7, 2, 10, 4, 5]
  else:
    doAssert data == @[1, 2, 3, 4, 5]

proc savedBound(pool: BorrowPool; k: int) {.raises.} =
  var data = @[1, 2, 3, 4]
  var last = k
  let left = data.toOpenArray(0, last)
  last = 3
  if k < 2:
    let right = data.toMutOpenArray(2, last)
    right[1] = left[k] + 10
    var task = submitBorrowed(left, pool, 0, sum, 1)
    doAssert task.finishBorrowed().value == 3
    doAssert right[1] == 12

proc main() {.raises.} =
  let pool = newBorrowPool(1)
  readParts(pool, 2, 2)
  readParts(pool, 3, 2)
  savedBound(pool, 1)

try: main()
except: doAssert false
