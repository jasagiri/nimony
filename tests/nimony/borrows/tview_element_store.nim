import std/assertions

type Reader = object
  data: openArray[int]

proc main =
  var a = @[1]
  var x = [Reader(data: []), Reader(data: [])]
  block:
    let full = toMutOpenArray(x)
    let part = full.toMutOpenArray(1, 1)
    part[0].data = toOpenArray(a)
  assert x[1].data[0] == 1
  x[0].data = []
  x[1].data = []
  a.add 2

main()

proc copyOne(v: MutOpenArray[int]; data: sink openArray[int]) =
  v[0] = data[0]

proc writeInt(v: MutOpenArray[int]) =
  var a = @[1]
  copyOne(v, toOpenArray(a))
  a.add 2  # the element is an int, it cannot store data's borrow

proc control =
  var a = [3]
  writeInt(toMutOpenArray(a))
  assert a[0] == 1

control()

proc replace =
  var a = @[3]
  var x: array[1, openArray[int]] = [[]]
  block:
    let v = toMutOpenArray(x)
    v[0] = toOpenArray(a)
  assert x[0].len == 1
  assert x[0][0] == 3
  let empty: openArray[int] = []
  x[0] = empty
  a.add 4

replace()
