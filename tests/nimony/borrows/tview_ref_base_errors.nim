type
  Shape = ref object of RootObj
    id: int
  Line = ref object of Shape
    points: openArray[int]
  Group = object
    first: Shape

proc keep(s: Shape; list: var seq[Shape]) = list.add s

proc returned(): Shape {.used.} =
  var a = @[1]
  result = Line(id: 1, points: toOpenArray(a))

proc forwarded(line: Line): Shape {.used.} = line

proc stored(list: var seq[Shape]) {.used.} =
  var a = @[1]
  let line = Line(id: 1, points: toOpenArray(a))
  let s: Shape = line
  list.add line
  keep(line, list)
  discard s.id

proc parts(): (Shape, int) {.used.} =
  var a = @[1]
  let line = Line(id: 1, points: toOpenArray(a))
  let g = Group(first: line)
  let list = [Shape(line)]
  result = (line, g.first.id + list[0].id)
