import std/assertions

type Reader = object
  data: openArray[int]
  pos: int

func reader(a: openArray[int]): Reader = Reader(data: a, pos: 0)
func both(a: openArray[int]): (openArray[int], openArray[int]) = (a, a)

proc main =
  var a = @[1]
  var b = @[2]
  var r = reader(a)
  r.data = toOpenArray(b)
  a.add 3 # no view field left pointing into a
  var pair = both(a)
  pair[0] = r.data
  pair[1] = r.data
  a.add 4
  assert pair[0][0] == 2
  assert pair[1][0] == 2

main()

type Pair = (openArray[int], openArray[int])
func forward(p: Pair): Pair = p

proc chained =
  var a = @[1]
  var p = forward(forward(forward(forward(both(a)))))
  assert p[0][0] == 1
  let empty: openArray[int] = []
  p[0] = empty
  assert p[1][0] == 1
  p[1] = empty
  a.add 2

chained()

type Nested = object
  readers: array[2, Reader]

func nested(a: openArray[int]): Nested =
  Nested(readers: [reader(a), reader(a)])

proc replaceNested =
  var a = @[1]
  var b = @[2]
  var n = nested(a)
  n.readers[0].data = toOpenArray(b)
  assert n.readers[1].data[0] == 1
  n.readers[1].data = toOpenArray(b)
  a.add 3
  assert n.readers[0].data[0] == 2

replaceNested()
