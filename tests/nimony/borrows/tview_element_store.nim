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
