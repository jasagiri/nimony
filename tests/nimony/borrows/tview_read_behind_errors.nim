# The storage behind the view must not change before the value is read.

type Reader = object
  data: openArray[int]

func wrap(s: seq[int]): Reader = Reader(data: toOpenArray(s))
proc show(a, b: int): int = a + b

type
  Point = object
    x, y: int
  Points = object
    data: openArray[Point]

func wrap(s: seq[Point]): Points = Points(data: toOpenArray(s))

proc clear[T](s: var seq[T]): int =
  s = @[]
  result = 7

proc constructors =
  var s = @[1, 2]
  discard (wrap(s).data[0], clear(s))
  discard [wrap(s).data[0], clear(s)]

proc arguments =
  var s = @[1, 2]
  discard show(wrap(s).data[0], clear(s))

proc picked =
  var s = @[1, 2]
  let t = @[3]
  discard ((wrap(t), wrap(s))[1].data[0], clear(s))

proc fields =
  var s = @[Point(x: 1, y: 2)]
  discard show(wrap(s).data[0].y, clear(s))

proc parameter(s: var seq[int]) =
  discard show(wrap(s).data[0], clear(s))

constructors()
arguments()
picked()
fields()
var g = @[1]
parameter g
