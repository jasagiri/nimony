import std/assertions

type
  Base = object of RootObj
    data: openArray[int]
  Reader = object of Base
    other: openArray[int]

proc copyBase =
  var a = @[1]
  var b = @[2]
  var r = Reader(data: toOpenArray(a), other: toOpenArray(b))
  let saved = Base(r)
  r.other = []
  b.add 3  # the base copy has no 'other'
  assert saved.data.len == 1
  assert addr(saved.data[0]) == addr(a[0])
  assert saved.data[0] == 1

copyBase()

func reader(a: openArray[int]): Reader = Reader(data: a, other: a)

proc replaceBoth =
  var a = @[1]
  var r = reader(a)
  r.data = []
  assert r.other[0] == 1
  r.other = []
  a.add 2

replaceBoth()

proc replaceBase =
  var a = @[1]
  var b = @[2]
  var r = Reader(data: toOpenArray(a), other: toOpenArray(b))
  Base(r) = Base(data: toOpenArray(b))
  a.add 3
  assert r.data[0] == 2
  Base(r).data = toOpenArray(a)
  assert r.data[0] == 1
  assert r.other[0] == 2

replaceBase()
