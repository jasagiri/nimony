import std/assertions

type Reader = object
  data: openArray[int]

func wrap(v: openArray[int]): Reader = Reader(data: v)
proc drop(a: sink seq[int]): int = a.len
proc read(r: Reader; count: int) = assert r.data[0] == count
proc consume(value: int; a: sink seq[int]) = assert value == a[0]

proc main =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  read((wrap(a), wrap(b))[0], drop(b))
  consume(wrap(c).data[0], c)  # only the copied int reaches the call

main()
