import std/assertions

type Reader = ref object
  left, right: openArray[int]

proc main() =
  var a = @[1, 2]
  var b = @[3, 4]
  var c = @[5, 6]
  block:
    let r = Reader(left: toOpenArray(a), right: toOpenArray(b))
    r.left = toOpenArray(c)
    a.add 7
    assert r.left[0] == 5
    assert r.right[1] == 4
    r[].right = r.left
    b.add 8
    assert r.right[1] == 6
  c.add 9
  assert a[2] + b[2] + c[2] == 24

main()
