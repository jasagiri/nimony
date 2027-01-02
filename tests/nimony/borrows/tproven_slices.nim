{.feature: "lastViewRead".}
import std/[borrowregions, syncio]

# A proof on one path, from an immutable local and an argument.
proc guarded(last, start: int) =
  let first = start
  var data = @[1, 2, 3, 4]
  if last < first:
    let a = data.toMutOpenArray(0, last)
    let b = data.toMutOpenArray(first, 3)
    a[last] = 11
    b[0] = 12
  echo data[1], " ", data[2]

# Reverse order on an array, using a guard to exclude underflow.
proc adjacent(k: int) =
  if k <= 0: return
  var data = [1, 2, 3, 4]
  let right = data.toMutOpenArray(k, 3)
  let left = data.toMutOpenArray(0, k - 1)
  left[k - 1] = 13
  right[0] = 14
  echo data[1], " ", data[2]

proc children(last, start: int) =
  var data = @[1, 2, 3, 4]
  var parent = data.toMutOpenArray()
  if last < start:
    var left = parent.toMutOpenArray(0, last)
    parent[start] = 15
    var right = parent.toMutOpenArray(start, 3)
    left[last] = 16
    right[1] = 17
  echo data[1], " ", data[2], " ", data[3]

# A half-open region ending at k is disjoint from a write or child at k.
proc regions(k: int) =
  var data = @[1, 2, 3, 4]
  var parent = data.borrowMut()
  var left = parent.reborrow(0, k)
  parent[k] = 18
  var right = parent.reborrow(k, 4)
  left[0] = 19
  right[1] = 20
  echo data[0], " ", data[2], " ", data[3]

guarded(1, 2)
adjacent(2)
children(1, 2)
regions(2)

# A caller-proved relation survives forwarding a var argument.
proc contract(data: var seq[int]; last, start: int) {.requires: last < start.} =
  let a = data.toOpenArray(0, last)
  let b = data.toMutOpenArray(start, 3)
  b[0] = a[0] + 1

proc update(data: var seq[int]; k: int) =
  if k > 0 and k < data.len:
    let left = data.toMutOpenArray(0, k - 1)
    let right = data.toMutOpenArray(k, data.len - 1)
    left[k - 1] = 7
    right[0] = 8

proc forwarded() =
  var data = @[1, 2, 3, 4]
  contract(data, 1, 3)
  update(data, 2)
  echo data[1], " ", data[2], " ", data[3]

forwarded()

proc mixed(last, start: int) =
  var data = [1, 2, 3, 4]
  var index = last
  let snapshot = index
  let left = data.toOpenArray(0, snapshot)
  index = start
  if snapshot < start:
    let right = data.toMutOpenArray(start, 3)
    right[0] = left[snapshot] + 20
  echo data[index]

mixed(1, 2)
