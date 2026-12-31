import std/assertions

type Reader = object
  data: openArray[int]
func wrap(a: openArray[int]): Reader = Reader(data: a)

proc main =
  var a = @[1, 2]
  var b = @[3]
  for x in (wrap(a), wrap(b))[0].data:
    b.add x
  a.add 4
  assert a.len == 3
  assert b.len == 3
  assert b[2] == 2

main()

iterator views(a: openArray[int]): openArray[int] =
  yield a

func first(a: openArray[int]): openArray[int] =
  for v in views(a): return v
  result = []

proc consume =
  var a = @[1]
  for v in views(a):
    assert v[0] == 1
  a.add 2
  assert first(a)[1] == 2

consume()

func throughLocal(a: openArray[int]): openArray[int] =
  let local = toOpenArray(a, 0, 0)
  for v in views(local): return v
  result = []

proc savedView =
  var a = @[1, 2]
  var b = @[3]
  var r = wrap(a)
  var saved: openArray[int] = []
  for v in views(r.data): saved = v
  r = wrap(b)
  assert saved[0] == 1
  assert r.data[0] == 3
  assert throughLocal(a).len == 1

savedView()

iterator both(x, y: openArray[int]): int =
  yield x[0]
  yield y[0]

iterator head(x, y: openArray[int]): openArray[int] =
  if y.len > 0: yield x

proc resumed =
  var a = @[1]
  var b = @[2]
  var c: seq[int] = @[]
  for i in both(a, b): c.add i
  var saved: openArray[int] = []
  for v in head(a, b): saved = v
  b.add 3  # saved borrows only a
  assert c.len == b.len
  assert saved[0] == 1

resumed()

proc writeThroughBinder =
  var a = @[5]
  var x = [Reader(data: [])]
  for item in x.mitems:
    item.data = toOpenArray(a)
  assert x[0].data.len == 1
  assert x[0].data[0] == 5
  x[0].data = []
  a.add 6

writeThroughBinder()

proc writeThroughDescriptor =
  var a = [2]
  block:
    var x = [toMutOpenArray(a)]
    for item in x.mitems:
      item[0] = 3  # writing through the yielded view is allowed
  assert a[0] == 3

writeThroughDescriptor()
