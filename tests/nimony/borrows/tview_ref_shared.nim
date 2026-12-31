import std/assertions

type Reader = ref object
  data: openArray[int]

proc main() =
  var a = @[1, 2]
  var b = @[3, 4]
  let r = Reader(data: toOpenArray(a))
  block:
    var other = r
    other = Reader(data: toOpenArray(a))
    other.data = toOpenArray(b)
    assert other.data[0] == 3
  b.add 5
  assert r.data[0] == 1

main()
