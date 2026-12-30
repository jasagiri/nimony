type
  Base = object of RootObj
    data: openArray[int]
  Reader = object of Base
    pos: int

proc copyBase =
  var a = @[1]
  var r = Reader(data: toOpenArray(a), pos: 1)
  let saved = Base(r)
  r.data = []
  a.add 2
  discard saved.data[0]

proc local(): Base =
  var a = @[1]
  let r = Reader(data: toOpenArray(a), pos: 1)
  result = Base(r)

copyBase()
discard local()
