{.feature: "lastViewRead".}
import std/[borrowregions, syncio]

proc risk(flag: bool) {.raises.} =
  if flag: raise IOError

proc copies(flag: bool) =
  var a = @[2, 3]
  let v = a.toOpenArray()
  let copy = v
  if flag:
    let part = copy
    let x = part[0] + part[1]
    a.add x
    echo a[2]
    return
  let n = v.len
  a.add n
  echo a[2]

proc cases(i: int) =
  var a = @[4, 5]
  let v = a.toOpenArray()
  case i
  of 0:
    a.add 6
  of 1:
    let x = v[0]
    a.add x
  else:
    if i == 2:
      let y = v[1]
      a.add y
    else:
      a.add 7
  echo a[2]

proc lastIteration() =
  var a = @[8, 9]
  let v = a.toOpenArray()
  var i = 0
  while i < 2:
    let n = v[i]
    if i == 1:
      a.add n
      break
    inc i
  echo a[2]

proc freshView() =
  var a = @[10]
  for i in 0..1:
    let v = a.toOpenArray()
    let n = v[0]
    a.add n
  echo a.len

proc exception(flag: bool) =
  var a = @[11, 12]
  let v = a.toOpenArray()
  try:
    risk(flag)
    echo v[0]
  except:
    let x = v[1]
    a.add x
    echo a[2]
  a.add 13
  echo a.len

proc cleanup() =
  var a = @[14]
  let v = a.toOpenArray()
  try:
    echo v.len
  finally:
    echo v[0]
  a.add 15
  echo a[1]

proc regions() =
  var data = @[1, 2]
  var root = data.borrowMut()
  var child = root.reborrow(0, 2)
  var nested = child.reborrow(0, 1)
  nested[0] = 16
  child[1] = 17
  var next = root.reborrow(1, 2)
  next[0] = 18
  echo root[0], " ", root[1]
  root[0] = 19
  data.add 20
  echo data[0], " ", data[2]

proc afterRisk(flag: bool) =
  var data = @[21]
  let v = data.toOpenArray()
  try:
    risk(flag)
    data.add 22
  except:
    echo v[0]
  echo data.len

proc mutableViews() =
  var data = @[1, 2]
  var v = data.toMutOpenArray()
  var child = v.toMutOpenArray(0, 1)
  child[0] = 23
  v[1] = 24
  let x = v[0]
  data.add 25
  echo x, " ", data[1]

proc split() =
  var data = @[1, 2, 3, 4]
  var pair = data.splitAtMut(2)
  var child = pair.left.reborrow(0, 1)
  pair.right[0] = 26
  child[0] = 27
  pair.left[1] = 28
  data.add 29
  echo data[0], " ", data[1], " ", data[2]

proc flags() =
  var data = @[true]
  let view = data.toOpenArray()
  let x = view[0]
  data.add false
  echo x

copies(true)
copies(false)
for i in 0..3: cases(i)
lastIteration()
freshView()
exception(false)
exception(true)
cleanup()
regions()
afterRisk(false)
afterRisk(true)
mutableViews()
split()
flags()
