# A copy of one field does not retain a sibling's borrow.
import std/assertions

type Pair = object
  left, right: openArray[int]

proc main =
  var a = @[1]
  var b = @[2]
  var pair = (Pair(left: toOpenArray(a), right: toOpenArray(b)), toOpenArray(b))
  let v = pair[0].left
  pair = (Pair(left: [], right: []), toOpenArray(a))
  b.add 3
  assert v[0] == 1

main()
