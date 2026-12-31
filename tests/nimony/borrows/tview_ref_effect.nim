import std/assertions

type Reader = ref object
  left, right: openArray[int]

proc remember(r: Reader; flag: bool) =
  if flag: r.right = r.left

proc size(x: openArray[int]): int = x.len

proc inspect(r: Reader): int =
  let v = r.right
  result = v.len
  if v.len > 0: assert r.right[0] > 0
  assert size(r.right) == result

proc main(flag: bool) =
  var a = @[1, 2]
  var b = @[3, 4]
  var c = @[5, 6]
  block:
    let r = Reader(left: toOpenArray(a), right: toOpenArray(b))
    assert inspect(r) == 2
    r.left = toOpenArray(c)
    a.add 7
    remember(r, flag)
    assert r.right[0] == (if flag: 5 else: 3)
    r.left = toOpenArray(a)
    r.right = r.left
    b.add 8
    c.add 9
    assert r.right[2] == 7
  assert b[2] + c[2] == 17

main(false)
main(true)
