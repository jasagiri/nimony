{.feature: "lastViewRead".}
import std/syncio

proc disjoint() =
  var data = @[1, 2, 3, 4]
  var parent = data.toMutOpenArray()
  var left = parent.toMutOpenArray(0, 1)
  var right = parent.toMutOpenArray(2, 3)
  left[0] = 5
  parent[1] = 6
  right[1] = 7
  var next = parent.toMutOpenArray(2, 3)
  next[0] = 8
  data.add 9
  echo data[0], " ", data[1], " ", data[2], " ", data[3], " ", data[4]

proc apart() =
  var data = @[1, 2, 3]
  var parent = data.toMutOpenArray()
  var child = parent.toMutOpenArray(0, 1)
  parent[2] = 10
  child[0] = 11
  parent[1] = 12
  data.add 13
  echo data[0], " ", data[1], " ", data[2], " ", data[3]

disjoint()
apart()

proc copied() =
  var data = @[1, 2]
  var parent = data.toMutOpenArray()
  var copy = parent
  copy[0] = 14
  parent[1] = 15
  data.add 16
  echo data[0], " ", data[1], " ", data[2]

copied()

proc readSibling() =
  var data = [1, 2, 3, 4]
  var parent = data.toMutOpenArray()
  let left = parent.toOpenArray(0, 1)
  let also = parent.toOpenArray(1, 2)
  let right = parent.toMutOpenArray(3, 3)
  right[0] = left[0] + also[0]
  parent[0] = 9

readSibling()

proc writeThenRead() =
  var data = [1, 2, 3]
  var parent = data.toMutOpenArray()
  let left = parent.toMutOpenArray(0, 0)
  let right = parent.toOpenArray(1, 2)
  left[0] = right[0]

writeThenRead()
