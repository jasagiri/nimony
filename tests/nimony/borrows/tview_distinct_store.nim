import std/assertions

type
  Reader = object
    data: openArray[int]
  Wrapped = distinct Reader
  View = distinct openArray[int]

func wrapped(a: openArray[int]): Wrapped = Wrapped(Reader(data: a))

proc main =
  var a = @[1]
  var b = @[2]
  var r = Wrapped(Reader(data: toOpenArray(a)))
  var other = wrapped(a)
  var v = View(toOpenArray(a))
  Reader(r).data = toOpenArray(b)
  Reader(other).data = toOpenArray(b)
  openArray[int](v) = toOpenArray(b)
  a.add 3
  assert Reader(r).data[0] == 2
  assert Reader(other).data[0] == 2
  assert openArray[int](v)[0] == 2

main()
