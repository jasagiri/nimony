{.feature: "lastViewRead".}
import std/syncio

proc split() =
  var data = @[1, 2, 3, 4]
  let p = addr data
  let q = p
  let left = q[].toMutOpenArray(0, 1)
  let right = data.toMutOpenArray(2, 3)
  left[1] = 5
  right[0] = 6
  echo data[1], " ", data[2]

proc redirected() =
  var data = @[1, 2, 3, 4]
  var other = @[5, 6, 7, 8]
  var p = addr data
  let q = p
  let left = p[].toMutOpenArray(0, 1)
  p = addr other
  let right = q[].toMutOpenArray(2, 3)
  left[1] = right[0]
  echo data[1], " ", p[][0]

split()
redirected()
