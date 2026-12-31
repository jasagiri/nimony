{.feature: "lastViewRead".}

proc writeEarly() =
  var data = @[1, 2]
  var parent = data.toMutOpenArray()
  var child = parent.toMutOpenArray(0, 1)
  data.add 3
  parent[0] = 4
  child[0] = 5

proc overlap() =
  var data = @[1, 2, 3]
  var parent = data.toMutOpenArray()
  var left = parent.toMutOpenArray(0, 1)
  var right = parent.toMutOpenArray(1, 2)
  left[0] = 4
  right[0] = 5

proc dynamic(i: int) =
  var data = @[1, 2, 3]
  var parent = data.toMutOpenArray()
  var child = parent.toMutOpenArray(0, 1)
  parent[i] = 4
  child[0] = 5

proc writeAll(x: MutOpenArray[int]) = x[0] = 7

proc forwarded() =
  var data = @[1, 2]
  var parent = data.toMutOpenArray()
  var child = parent.toMutOpenArray(0, 1)
  writeAll(parent)
  child[0] = 5

proc rebound(flag: bool) =
  var data = @[1, 2, 3, 4]
  var parent = data.toMutOpenArray()
  var child = parent.toMutOpenArray(0, 1)
  if flag:
    child = parent.toMutOpenArray(2, 3)
  parent[3] = 6
  child[0] = 8

writeEarly()
overlap()
dynamic(1)
forwarded()
rebound(true)

proc copied() =
  var data = @[1, 2]
  var parent = data.toMutOpenArray()
  var copy = parent
  parent[0] = 17
  copy[0] = 18

proc copyWhileHeld() =
  var data = @[1, 2]
  var parent = data.toMutOpenArray()
  var child = parent.toMutOpenArray(0, 0)
  var copy = parent
  child[0] = 19
  copy[0] = 20

copied()
copyWhileHeld()

proc convertedRead() =
  var data = @[1, 2, 3]
  var parent = data.toMutOpenArray()
  let left = parent.toOpenArray(0, 1)
  let right = parent.toMutOpenArray(1, 2)
  right[0] = left[0]

convertedRead()

proc overlappingRead() =
  var data = [1, 2, 3]
  var parent = data.toMutOpenArray()
  let left = parent.toMutOpenArray(0, 1)
  let right = parent.toOpenArray(1, 2)
  left[0] = right[0]

proc explicitConversion() =
  var data = @[1, 2, 3]
  var parent = data.toMutOpenArray()
  let read = parent.toOpenArray().toOpenArray(0, 1)
  parent[1] = 9
  discard read[1]

overlappingRead()
explicitConversion()
