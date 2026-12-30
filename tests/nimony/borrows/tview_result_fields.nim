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
