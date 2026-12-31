type Window = object
  data: openArray[int]

proc sibling() =
  var a = @[1]
  var items = [Window(data: []), Window(data: [])]
  items[^1] = Window(data: toOpenArray(a))
  items[0].data = []
  a.add 2
  discard items

proc overwrite() =
  var a = @[1]
  var items = [Window(data: []), Window(data: [])]
  block:
    let v = toMutOpenArray(items)
    v[0] = Window(data: toOpenArray(a))
    v[1] = Window(data: [])
  a.add 2
  discard items

sibling()
overwrite()

proc fields() =
  var a = @[1]
  var items = [Window(data: []), Window(data: [])]
  block:
    let v = toMutOpenArray(items)
    v[1].data = toOpenArray(a)
    v[0].data = []
  a.add 2
  discard items

fields()

proc previous() =
  var a = @[1]
  var b = @[2]
  var items = [Window(data: toOpenArray(a)), Window(data: toOpenArray(b))]
  block:
    let v = toMutOpenArray(items)
    v[0].data = []
  b.add 3
  discard items

previous()

proc subview() =
  var a = @[1]
  var items: array[4..6, Window] = [Window(data: []), Window(data: []), Window(data: [])]
  block:
    let part = toMutOpenArray(items, 5, 6)
    part[^1] = Window(data: toOpenArray(a))
  items[5].data = []
  a.add 3
  discard items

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
  b.add 3
  discard saved.len

selected()

proc fromEnd() =
  var a = @[1]
  var b = @[2]
  var items = [Window(data: []), Window(data: [])]
  items[^1].data = toOpenArray(a)
  block:
    let v = toMutOpenArray(items)
    v[^2].data = toOpenArray(b)
  a.add 3
  b.add 4
  discard items

fromEnd()
