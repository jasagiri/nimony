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

proc assign =
  var a = @[7]
  var other = Box(data: @[0])
  let view = toOpenArray(a)
  other.data = a
  other.data[0] = 8
  assert view[0] == 7
  assert other.data[0] == 8

type Link = object
  item {.cursor.}: Unique

proc cursors =
  var a = Unique(data: @[9])
  let view = toOpenArray(a.data)
  var link = Link(item: a)
  var tmp {.cursor.} = a
  tmp = a
  link.item = a
  assert tmp.data[0] == 9
  assert link.item.data[0] == view[0]

assign()
cursors()

type Both = object
  view: openArray[int]
  owner: Box

proc constructed =
  var a = @[1]
  var b = @[2]
  var pair = (toOpenArray(a), [a])
  pair[1][0][0] = 3
  assert pair[0][0] == 1
  var both = Both(view: [], owner: Box(data: @[]))
  both = Both(view: toOpenArray(b), owner: Box(data: b))
  both.owner.data[0] = 4
  assert both.view[0] == 2

proc check(v: openArray[int]; box: sink Box) =
  var other = box
  other.data[0] = 6
  assert v[0] == 5

proc arguments =
  var a = @[5]
  let view = toOpenArray(a)
  check(view, Box(data: a))

constructed()
arguments()

proc inspect(v: openArray[int]; value: int) =
  assert v[0] == 1
  assert value == 2

proc hoisted =
  var a = @[5]
  var b = @[1]
  check(a, Box(data: a))
  inspect(b, (block:
    var x = b
    x[0] = 2
    x[0]))

hoisted()

type
  Alias = distinct Box
  Base = object of RootObj
    items: seq[int]
  Child = object of Base

proc converted =
  var a = @[1]
  var b = Alias(Box(data: @[2]))
  var c = Child(items: @[3])
  let x = toOpenArray(a)
  let y = toOpenArray(Box(b).data)
  let z = toOpenArray(c.items)
  var p = Alias(Box(data: a))
  var q = Box(b).data
  var r = Base(c)
  Box(p).data[0] = 4
  q[0] = 5
  r.items[0] = 6
  assert x[0] == 1
  assert y[0] == 2
  assert z[0] == 3

converted()

proc checkAlias(v: openArray[int]; item: sink Alias) =
  var copy = item
  Box(copy).data[0] = 2
  assert v[0] == 1

proc convertedArgument =
  var a = @[1]
  checkAlias(a, Alias(Box(data: a)))

convertedArgument()
