import std/assertions

type Reader = object
  data: openArray[int]

func wrap(a: openArray[int]): Reader = Reader(data: a)
proc append(r: Reader; dst: var seq[int]) = dst.add r.data[0]

proc main =
  var a = @[1]
  var b = @[2]
  append(Reader(data: toOpenArray(b)), a)
  append((wrap(a), wrap(b))[1], a)
  assert a.len == 3
  assert a[1] == 2
  assert a[2] == 2

main()
