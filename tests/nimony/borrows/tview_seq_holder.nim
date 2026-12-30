import std/assertions

type Bag = object
  views: seq[openArray[int]]

proc replace =
  var a = @[1]
  var b = @[2]
  var x = Bag(views: @[toOpenArray(a)])
  assert x.views[0][0] == 1
  x = Bag(views: @[toOpenArray(b)])
  a.add 3
  assert x.views[0][0] == 2

replace()

type Pack[T] = object
  item: T

proc ordinary =
  var a = @[1]
  let x = Pack[seq[int]](item: a)
  a.add 2
  assert x.item.len == 1

ordinary()

proc inTuple =
  var a = @[1]
  var x = (1, [@[toOpenArray(a)]])
  assert x[1][0][0][0] == 1
  let empty: seq[openArray[int]] = @[]
  x[1][0] = empty
  a.add 2
  assert x[1][0].len == 0

inTuple()

type Both = object
  source: openArray[int]
  saved: seq[openArray[int]]

proc spread(x: var Both) = x.saved.add x.source

proc clearFields =
  var a = @[1]
  var x = Both(source: toOpenArray(a), saved: @[])
  spread(x)
  x.source = []
  assert x.saved[0][0] == 1
  x.saved = @[]
  a.add 2

clearFields()
