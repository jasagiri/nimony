type
  Base = object of RootObj
    data: openArray[int]
  Reader = object of Base
    other: openArray[int]
  Wrapped = distinct Base
  Views = distinct array[1, openArray[int]]

proc store =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  var r = Reader(data: toOpenArray(a), other: toOpenArray(b))
  Wrapped(Base(r)) = Wrapped(Base(data: toOpenArray(c)))
  var v = Views([toOpenArray(c)])
  array[1, openArray[int]](v)[0] = toOpenArray(a)
  a.add 4
  b.add 5
  c.add 6
  discard r.other.len

store()
