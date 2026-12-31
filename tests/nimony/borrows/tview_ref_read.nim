import std/assertions

type Pair = ref object
  first, second: openArray[int]

proc main() =
  var a = @[1, 2]
  var b = @[3, 4]
  block:
    var part = toOpenArray(a)
    block:
      let pair = Pair(first: toOpenArray(a), second: toOpenArray(b))
      part = pair.second
    a.add 5
    assert part[1] == 4
  b.add 6
  assert a[2] + b[2] == 11

main()
