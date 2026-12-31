{.feature: "lastViewRead".}
import std/[assertions, borrowtasks]
import deps/[mindirectsources, mresultsources]

type
  Row = ref object
    items: openArray[int]
  Store = object
    row: Row

func total(items: openArray[int]; n: int): int {.nimcall.} =
  result = n
  for i in items: result += i

proc example(k: int; first: bool) {.raises.} =
  var a = @[1, 2, 3, 4]
  var b = @[5, 6]
  var c = @[7, 8]
  if k > 0 and k < a.len:
    let left = a.toMutOpenArray(0, k - 1)
    let right = a.toMutOpenArray(k, a.len - 1)
    left[k - 1] = 9
    right[0] = 10
  let row = Row(items: a.toOpenArray())
  let store = Store(row: row)
  block:
    let pick: Selector[int] = window[int]
    let chosen = pick(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), first)
    store.row.items = chosen
    a.add 11
    var task = startBorrowed(chosen, 0, total, 1)
    let part = task.waitBorrowed()
    doAssert part.value == row.items[0]
    doAssert task.finishBorrowed().value == (if first: 11 else: 15)
  row.items = a.toOpenArray()
  b.add 12
  c.add 13
  doAssert store.row.items[1] + store.row.items[2] == 19

try:
  example(2, true)
  example(2, false)
except: doAssert false
