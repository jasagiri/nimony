import std/assertions

type Reader = object
  data: openArray[int]
func wrap(a: openArray[int]): Reader = Reader(data: a)

proc main =
  var a = @[1, 2]
  var b = @[3]
  for x in (wrap(a), wrap(b))[0].data:
    b.add x
  a.add 4
  assert a.len == 3
  assert b.len == 3
  assert b[2] == 2

main()

iterator views(a: openArray[int]): openArray[int] =
  yield a

func first(a: openArray[int]): openArray[int] =
  for v in views(a): return v
  result = []

proc consume =
  var a = @[1]
  for v in views(a):
    assert v[0] == 1
  a.add 2
  assert first(a)[1] == 2

consume()
