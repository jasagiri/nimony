import std/assertions

type Reader = ref object
  data: openArray[int]

proc main() =
  var a = @[3, 5]
  var b = @[7, 9]
  block:
    var r = Reader(data: toOpenArray(a))
    block:
      let copy = r
      r = Reader(data: toOpenArray(b))
      assert copy.data[0] == 3
      assert r.data[1] == 9
    a.add 11
    assert r.data[0] == 7
  b.add 13
  assert a[2] + b[2] == 24

main()
