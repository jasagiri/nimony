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

type Extended = object of Base
  other: openArray[int]

func reader(a: openArray[int]): Extended = Extended(data: a, other: a)

proc keepInherited =
  var a = @[1]
  var r = reader(a)
  r.other = []
  a.add 2
  discard r.data[0]

keepInherited()
