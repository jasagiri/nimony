import std/assertions

type Reader = object
  data: openArray[int]

proc pick(r: var Reader): var Reader = r

proc main =
  var a = @[1]
  var b = @[2]
  var x = [Reader(data: []), Reader(data: [])]
  pick(pick(x[0])).data = toOpenArray(a)
  pick(x[1]) = Reader(data: toOpenArray(b))
  assert x[1].data[0] == 2
  x[1].data = []
  b.add 3
  assert x[0].data[0] == 1
  x[0] = Reader(data: [])
  a.add 4

main()
