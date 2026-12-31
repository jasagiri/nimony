{.feature: "lastViewRead".}
import std/borrowregions

proc touching(last, start: int) =
  var data = @[1, 2, 3, 4]
  if last <= start:
    let a = data.toMutOpenArray(0, last)
    let b = data.toMutOpenArray(start, 3)
    a[0] = b[0]

proc changed() =
  var data = @[1, 2, 3, 4]
  var k = 2
  let a = data.toMutOpenArray(0, k)
  k = 0
  let b = data.toMutOpenArray(1, 3)
  a[0] = b[0]

proc changedChild() =
  var data = @[1, 2, 3, 4]
  var parent = data.toMutOpenArray()
  var k = 2
  let a = parent.toMutOpenArray(0, k)
  k = 0
  parent[1] = 5
  a[0] = 6

proc afterJoin(last, start: int) =
  var data = @[1, 2, 3, 4]
  let a = data.toMutOpenArray(0, last)
  if last < start:
    let b = data.toMutOpenArray(start, 3)
    b[0] = 7
  let c = data.toMutOpenArray(start, 3)
  a[0] = c[0]

proc rebound(flag: bool; k: int) =
  var data = @[1, 2, 3, 4]
  var parent = data.toMutOpenArray()
  var child = parent.toMutOpenArray(0, 1)
  if flag:
    child = parent.toMutOpenArray(2, 3)
  if k > 1:
    parent[k] = 8
  child[0] = 9

proc overlap(k: int) =
  var data = @[1, 2, 3, 4]
  var parent = data.borrowMut()
  var child = parent.reborrow(k, 4)
  parent[k] = 10
  child[0] = 11

proc unchecked(k: int) =
  var data = @[1, 2, 3, 4]
  let a = data.toMutOpenArray(0, k)
  let b = data.toMutOpenArray(k + 1, 3)
  a[0] = b[0]

touching(1, 1)
changed()
changedChild()
afterJoin(1, 1)
rebound(true, 2)
overlap(2)
unchecked(2)

proc localIndices() =
  var data = @[1, 2, 3, 4]
  let first = data.toOpenArray(1, 3)
  let child = first.toOpenArray(0, 1)
  let other = data.toMutOpenArray(2, 3)
  other[0] = child[1]

proc changedRead() =
  var data = @[1, 2, 3, 4]
  var k = 2
  let first = data.toOpenArray(0, k)
  k = 0
  let other = data.toMutOpenArray(1, 3)
  other[0] = first[0]

localIndices()
changedRead()
