import std/assertions

type Windows = seq[openArray[int]]

iterator one(a: openArray[int]): Windows = yield @[a]
iterator each(x: Windows): Windows = yield x

proc keep =
  var a = @[2]
  var saved: Windows = @[]
  for part in one(a): saved = part
  assert saved[0][0] == 2
  saved = @[]
  a.add 3
  block:
    var x: Windows = @[toOpenArray(a)]
    for part in each(x): saved = part
    x = @[]
  assert saved[0][1] == 3
  assert addr(saved[0][0]) == addr(a[0])

keep()

type Holder = object
  data: array[1, int]

iterator parts(x: Holder): Windows = yield @[toOpenArray(x.data)]

proc arrayAddress =
  let x = Holder(data: [7])
  var saved: Windows = @[]
  for part in parts(x): saved = part
  assert addr(saved[0][0]) == addr(x.data[0])

arrayAddress()

proc copyItems =
  var a = @[4]
  var saved: openArray[int] = []
  block:
    var x: Windows = @[toOpenArray(a)]
    for v in x: saved = v
    x = @[]
  assert addr(saved[0]) == addr(a[0])
  saved = []
  a.add 5

copyItems()
