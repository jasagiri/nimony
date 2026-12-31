{.feature: "lastViewRead".}
{.feature: "borrowedFields".}
import std/[assertions, borrowtasks, tables]
import deps/mresultsources

type
  Reader[T] = object
    item: lent T
  Writer[T] = object
    item: var T

func sum(view: openArray[int]): int {.nimcall.} =
  result = 0
  for item in view: result += item

func keep(): bool {.nimcall, raises.} = false

proc pipeline() {.raises.} =
  var x = 1
  var y = 2
  second(0, x, y) = 10
  block:
    let writer = Writer[int](item: y)
    inc writer.item
    let reader = Reader[int](item: writer.item)
    doAssert reader.item == 11
  var a = @[x, y, 3, 4]
  var b = @[5]
  var c = @[6]
  block:
    let view = window(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), true)
    a.add view[0]
  let copy = a.toOpenArray()
  let first = copy[0]
  a.add first
  block:
    let left = a.toMutOpenArray(0, 2)
    let right = a.toMutOpenArray(3, 5)
    left[0] = 2
    right[0] = 8
    doAssert left[0] + right[0] == 10
  var cache = initTable[int, openArray[int]]()
  cache[1] = a.toOpenArray()
  cache[2] = b.toOpenArray()
  cache.del(2)
  b.add 42
  let r = runBorrowed(cache.getOrQuit(1), sum, keep)
  doAssert not r.cancelled and r.value == 30
  cache.clear()
  a.add r.value
  doAssert a.len == 7 and a[6] == 30

try:
  pipeline()
except:
  doAssert false
