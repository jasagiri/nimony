import std/assertions

type Pair = ref object
  left, right: openArray[int]

proc duplicate(v: openArray[int]): Pair {.noinline.} =
  Pair(left: v, right: v)

proc main() =
  var a = @[1, 2]
  var b = @[3, 4]
  var c = @[5, 6]
  block:
    let pair = duplicate(toOpenArray(a))
    let alias = pair
    pair.left = toOpenArray(b)
    assert alias.right[0] == 1
    alias.right = toOpenArray(c)
    a.add 7
    assert pair.right[0] == 5
    assert alias.left[1] == 4
  b.add 8
  c.add 9
  assert a[2] + b[2] + c[2] == 24

main()
