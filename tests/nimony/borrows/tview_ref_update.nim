import std/assertions

type Reader = ref object
  left, right: openArray[int]

proc main() =
  var a = @[1, 2]
  var b = @[3, 4]
  var c = @[5, 6]
  block:
    let original = Reader(left: toOpenArray(a), right: toOpenArray(b))
    let alias = original
    let again = alias
    again.left = toOpenArray(c)
    a.add 7
    assert original.left[0] == 5
    original.right = alias.left
    b.add 8
    assert again.right[1] == 6
  c.add 9
  assert a[2] + b[2] + c[2] == 24

main()
