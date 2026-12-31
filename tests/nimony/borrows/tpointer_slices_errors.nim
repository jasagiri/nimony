{.feature: "lastViewRead".}

proc overlap() =
  var data = @[1, 2, 3, 4]
  let p = addr data
  let q = p
  let left = data.toMutOpenArray(0, 1)
  let right = q[].toMutOpenArray(1, 3)
  left[0] = right[0]

proc movedBound() =
  var data = @[1, 2, 3, 4]
  let p = addr data
  var edge = 2
  let left = p[].toMutOpenArray(0, edge)
  edge = 1
  let right = data.toMutOpenArray(edge, 3)
  left[0] = right[0]
