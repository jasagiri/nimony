import std/assertions

type
  Shape = ref object of RootObj
    id: int
  Line = ref object of Shape
    points: openArray[int]
  Label = ref object of Shape
    text: string

proc number(s: Shape): int = s.id

proc main() =
  var a = @[1, 2]
  block:
    let line = Line(id: 3, points: toOpenArray(a))
    # The callee only reads the object.
    assert number(line) + number(Line(id: 4, points: toOpenArray(a))) == 7
    assert line.points[1] == 2
  a.add 5
  # Nothing is borrowed here.
  var shapes: seq[Shape] = @[]
  shapes.add Line(id: 6, points: [])
  shapes.add Label(id: 7, text: "x")
  let s = shapes[1]
  if s of Label: assert Label(s).text == "x"
  assert number(shapes[0]) == 6 and a.len == 3

main()
