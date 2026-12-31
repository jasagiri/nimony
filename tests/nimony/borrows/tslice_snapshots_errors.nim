{.feature: "lastViewRead".}
import std/borrowregions

# A guard on the new value says nothing about the old endpoint.
proc stale(original: int) =
  var data = @[1, 2, 3, 4]
  var last = original
  let left = data.toMutOpenArray(0, last)
  last = 0
  if last < 1:
    let right = data.toMutOpenArray(1, 3)
    left[0] = right[0]

# Both paths have to preserve strict separation.
proc joined(flag: bool) =
  var data = [1, 2, 3, 4]
  var edge = 1
  let left = data.toMutOpenArray(0, edge)
  if flag:
    edge = 2
  let right = data.toMutOpenArray(edge, 3)
  left[0] = right[0]

proc overlap() =
  var data = @[1, 2, 3, 4]
  var parent = data.borrowMut()
  var edge = 2
  var left = parent.reborrow(0, edge)
  edge = 1
  parent[edge] = 5
  left[0] = 6

# The endpoint in this iteration belongs to the old slice, not to j.
proc carry() =
  var data = @[1, 2, 3, 4]
  var saved = data.toMutOpenArray(3, 3)
  for j in 1..2:
    if j == 1:
      let part = data.toMutOpenArray(0, j)
      saved = part
    else:
      let other = data.toMutOpenArray(1, 2)
      saved[0] = other[0]

# The first operation can overflow even when the net offset would fit.
proc intermediate(k: int) =
  var data = [1, 2, 3, 4]
  if k < high(int):
    let first = data.toMutOpenArray(0, k)
    let second = data.toMutOpenArray((k + 2) - 1, 3)
    first[0] = second[0]

stale(2)
joined(false)
overlap()
carry()
intermediate(1)

proc rebound() =
  var data = [1, 2, 3, 4]
  var edge = 2
  var left = data.toMutOpenArray(3, 3)
  left = data.toMutOpenArray(0, edge)
  edge = 1
  let right = data.toMutOpenArray(edge, 3)
  left[0] = right[0]

proc copied() =
  var data = [1, 2, 3, 4]
  var edge = 2
  let left = data.toMutOpenArray(0, edge)
  let copy = left
  edge = 1
  let right = data.toMutOpenArray(edge, 3)
  copy[0] = right[0]

rebound()
copied()
