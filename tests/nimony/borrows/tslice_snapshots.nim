{.feature: "lastViewRead".}
import std/[borrowregions, syncio]

proc beforeChange(k: int) =
  var data = @[1, 2, 3, 4]
  var last = k
  let left = data.toOpenArray(0, last)
  last = 3
  if k < 2:
    let right = data.toMutOpenArray(2, 3)
    right[1] = left[k] + 10
  echo data[last]

proc acrossJoin(flag: bool) =
  var data = [1, 2, 3, 4]
  var last = 1
  let left = data.toMutOpenArray(0, last)
  if flag:
    last = 2
  else:
    last = 3
  let right = data.toMutOpenArray(last, 3)
  left[0] = 13
  right[0] = 14
  echo data[0], " ", data[last]

proc siblings() =
  var data = @[1, 2, 3, 4]
  var parent = data.toMutOpenArray()
  var edge = 1
  let left = parent.toMutOpenArray(0, edge)
  edge = 3
  parent[edge] = 15
  let right = parent.toMutOpenArray(2, edge)
  left[1] = 16
  right[0] = 17
  echo data[1], " ", data[2], " ", data[3]

proc regions() =
  var data = @[1, 2, 3, 4]
  var parent = data.borrowMut()
  var edge = 2
  var left = parent.reborrow(0, edge)
  edge = 3
  var right = parent.reborrow(edge, 4)
  left[1] = 18
  right[0] = 19
  echo data[1], " ", data[3]

proc walk() =
  var data = [1, 2, 3, 4]
  var k = 1
  while k < 4:
    if k > 0:
      let left = data.toMutOpenArray(0, k - 1)
      let right = data.toMutOpenArray(k, 3)
      right[0] = left[k - 1] + 2
    inc k
  echo data[1], " ", data[2], " ", data[3]

proc each() =
  var data = [1, 2, 3, 4]
  for i in 1..3:
    let k = i
    if k > 0:
      let left = data.toMutOpenArray(0, k - 1)
      let right = data.toMutOpenArray(k, 3)
      right[0] = left[k - 1] + 3
  echo data[1], " ", data[2], " ", data[3]

proc shifted(k: int) =
  var data = [1, 2, 3, 4]
  if k >= 0 and k <= 1:
    let a = data.toMutOpenArray(0, k)
    let b = data.toMutOpenArray(1 + (k + 1), 3)
    b[0] = a[0] + 20
  echo data[3]

beforeChange(1)
acrossJoin(true)
acrossJoin(false)
siblings()
regions()
walk()
each()
shifted(1)

proc nextIndex(k: int) =
  if k >= 0 and k < 3:
    var data = [1, 2, 3, 4]
    var edge = k
    let left = data.toMutOpenArray(0, edge)
    inc edge
    let right = data.toMutOpenArray(edge, 3)
    right[0] = left[k] + 20
    echo data[edge]

proc rebound() =
  var data = [1, 2, 3, 4]
  var last = 1
  var left = data.toMutOpenArray(3, 3)
  left = data.toMutOpenArray(0, last)
  last = 3
  let right = data.toMutOpenArray(2, 3)
  right[1] = left[1] + 21
  echo data[last]

proc copied() =
  var data = [1, 2, 3, 4]
  var index = 1
  let left = data.toMutOpenArray(0, index)
  let copy = left
  index = 3
  let right = data.toMutOpenArray(2, 3)
  right[1] = copy[1] + 22
  echo data[index]

nextIndex(1)
rebound()
copied()

proc binder() =
  var data = [1, 2, 3, 4]
  for k in 1..3:
    if k > 0:
      let left = data.toMutOpenArray(0, k - 1)
      let right = data.toMutOpenArray(k, 3)
      right[0] = left[k - 1] + 4
  echo data[1], " ", data[2], " ", data[3]

proc transitive(low, mid, high: int) =
  var data = [1, 2, 3, 4]
  var edge = low
  let left = data.toMutOpenArray(0, edge)
  edge = high
  if low < mid and mid < high:
    let right = data.toMutOpenArray(edge, 3)
    right[0] = left[0] + 24
  echo data[3]

binder()
transitive(1, 2, 3)
