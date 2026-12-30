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
  assert saved.data[0] == 1

copyBase()
