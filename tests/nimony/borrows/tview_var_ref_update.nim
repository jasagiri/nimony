import std/assertions

type Reader = ref object
  data: openArray[int]

proc main() =
  var a = @[1, 2]
  var b = @[3, 4]
  var c = @[5, 6]
  block:
    var root = Reader(data: toOpenArray(a))
    var first = root
    let second = first
    second.data = toOpenArray(b)
    a.add 7
    assert root.data[0] == 3
    root.data = toOpenArray(c)
    b.add 8
    assert first.data[1] == 6
    assert second.data[0] == 5
  c.add 9
  assert a[2] + b[2] + c[2] == 24

main()
