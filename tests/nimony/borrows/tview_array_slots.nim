import std/assertions

type Window = object
  data: openArray[int]

proc last() =
  var a = @[1]
  var items: array[4..6, Window] = [Window(data: []), Window(data: []), Window(data: [])]
  items[^1] = Window(data: toOpenArray(a))
  let first = items[4]
  assert items[6].data[0] == 1
  items[6].data = []
  a.add 2
  assert first.data.len == 0

proc alias() =
  var a = @[1]
  var items = [Window(data: []), Window(data: [])]
  block:
    let s = toMutOpenArray(items)
    let v = s
    v[1] = Window(data: toOpenArray(a))
    v[1] = Window(data: [])
  a.add 2
  assert items[1].data.len == 0

last()
alias()

proc fields() =
  var a = @[1]
  var items = [Window(data: []), Window(data: [])]
  block:
    let v = toMutOpenArray(items)
    v[1].data = toOpenArray(a)
    assert v[1].data[0] == 1
  let first = items[0].data
  items[1].data = []
  a.add 2
  assert first.len == 0

fields()

proc previous() =
  var a = @[1]
  var b = @[2]
  var items = [Window(data: toOpenArray(a)), Window(data: toOpenArray(b))]
  block:
    let v = toMutOpenArray(items)
    v[0].data = []
  a.add 3
  assert items[1].data[0] == 2

previous()

proc subview() =
  var a = @[1]
  var b = @[2]
  var items: array[4..6, Window] = [Window(data: []), Window(data: []), Window(data: [])]
  block:
    let part = toMutOpenArray(items, 5, 6)
    part[^1] = Window(data: toOpenArray(a))
    let head = toMutOpenArray(part, 0, 0)
    head[0].data = toOpenArray(b)
  assert items[5].data[0] == 2
  assert items[6].data[0] == 1
  items[5].data = []
  b.add 3
  items[6].data = []
  a.add 4

subview()

proc selected() =
  var a = @[1]
  var b = @[2]
  let empty = Window(data: [])
  var items = [Window(data: toOpenArray(a)), Window(data: toOpenArray(b))]
  var saved: openArray[int] = []
  block:
    let v = toOpenArray(items)
    saved = v[1].data
  items = [empty, empty]
  a.add 3
  assert saved[0] == 2

selected()

proc fromEnd() =
  var a = @[1]
  var b = @[2]
  var items = [Window(data: []), Window(data: [])]
  items[^1].data = toOpenArray(a)
  block:
    let v = toMutOpenArray(items)
    v[^2].data = toOpenArray(b)
  assert items[0].data[0] == 2
  assert items[1].data[0] == 1
  items[^1].data = []
  a.add 3
  items[^2].data = []
  b.add 4

fromEnd()
