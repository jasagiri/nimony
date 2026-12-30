import std/assertions

type Box = object
  data: seq[int]

proc direct =
  var a = @[1]
  let view = toOpenArray(a)
  var other = a
  other[0] = 2
  assert view[0] == 1
  assert other[0] == 2

proc field =
  var box = Box(data: @[3])
  let view = toOpenArray(box.data)
  var other = box.data
  other[0] = 4
  assert view[0] == 3
  assert other[0] == 4

# A disjoint field and an owner whose view is gone can still move.
type Unique = object
  data: seq[int]

proc `=copy`(dst: var Unique; src: Unique) {.error.}
proc `=dup`(src: Unique): Unique {.error.}

proc after =
  var pair = (Unique(data: @[5]), Unique(data: @[6]))
  block:
    let view = toOpenArray(pair[0].data)
    let right = pair[1]
    assert right.data[0] == 6
    assert view[0] == 5
  let left = pair[0]
  assert left.data[0] == 5

direct()
field()
after()
