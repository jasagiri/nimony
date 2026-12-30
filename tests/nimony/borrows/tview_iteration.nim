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
