import std/assertions

type Holder = object
  left, right: openArray[int]
  pos: int

proc update(h: var Holder) =
  let saved = h.left
  inc h.pos
  h.right = h.left
  assert saved[0] == h.right[0]

proc main =
  var a = @[1]
  var h = Holder(left: toOpenArray(a), right: [], pos: 0)
  update(h)
  assert h.pos == 1
  assert h.right[0] == 1

main()
