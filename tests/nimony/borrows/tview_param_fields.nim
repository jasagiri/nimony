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

proc release =
  var a = @[1]
  var b = @[2]
  var pair = (Holder(left: toOpenArray(a), right: [], pos: 0), toOpenArray(b))
  update(pair[0])
  let empty: openArray[int] = []
  pair[1] = empty
  b.add 3  # the call could not reach this sibling
  pair[0].left = empty
  pair[0].right = empty
  a.add 4  # all possible copies are gone

release()

type Nested = object
  h: Holder

proc advance(n: var Nested) = update(n.h)

proc releaseNested =
  var a = @[1]
  var n = Nested(h: Holder(left: toOpenArray(a), right: [], pos: 0))
  advance(n)
  n.h.left = []
  assert n.h.right[0] == 1
  n.h.right = []
  a.add 2

releaseNested()

type
  Base = object of RootObj
    a, b: openArray[int]
  Derived = object of Base
    pos: int
  Wrapped = distinct Holder

proc viaBase(x: var Derived) =
  Base(x).b = Base(x).a

proc viaDistinct(x: var Wrapped) =
  Holder(x).right = Holder(x).left

proc converted =
  var a = @[1]
  var d = Derived(a: toOpenArray(a), b: [], pos: 0)
  var w = Wrapped(Holder(left: toOpenArray(a), right: [], pos: 0))
  viaBase(d)
  viaDistinct(w)
  assert d.b[0] == 1
  assert Holder(w).right[0] == 1

converted()
