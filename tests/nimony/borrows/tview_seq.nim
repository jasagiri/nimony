import std/assertions

type Windows = seq[openArray[int]]

proc main =
  var a = @[1]
  var x: Windows = @[]
  x.add toOpenArray(a)
  assert x.len == 1
  assert x[0][0] == 1
  x = @[]
  a.add 2
  assert a.len == 2

main()

proc copyOne(x: var seq[int]; v: sink openArray[int]) =
  x.add v[0]

proc numbers =
  var a = @[3]
  var x: seq[int] = @[]
  copyOne(x, toOpenArray(a))
  a.add 4
  assert x[0] == 3

numbers()

proc construct =
  var a = @[1]
  var b = @[2]
  var x: Windows = @[]
  block:
    let views = [toOpenArray(a)]
    x = @views
  assert x[0][0] == 1
  x = @[toOpenArray(b)]
  a.add 3
  assert x[0][0] == 2
  x = @[]
  b.add 4

construct()

type Reader = object
  data: openArray[int]

proc throughField =
  var a = @[7]
  var x = @[Reader(data: [])]
  for r in x.mitems:
    r.data = toOpenArray(a)
  assert x[0].data.len == 1
  assert x[0].data[0] == 7
  x = @[]
  a.add 8

throughField()

func duplicate(x: Windows): Windows = x

proc surviveCopy =
  var a = @[3]
  var saved: Windows = @[]
  block:
    var x: Windows = @[toOpenArray(a)]
    saved = duplicate(x)
    x = @[]
  assert saved[0][0] == 3
  assert addr(saved[0][0]) == addr(a[0])
  saved = @[]
  a.add 4

surviveCopy()

func first(x: Windows): openArray[int] = x[0]

proc readElement =
  var a = @[9]
  var saved: openArray[int] = []
  block:
    var x: Windows = @[toOpenArray(a)]
    saved = first(x)
    let other = x[0]
    x = @[]
    assert other[0] == 9
  assert addr(saved[0]) == addr(a[0])

readElement()

proc takeOne(dst: var Windows; src: sink Windows) = dst.add src[0]

proc transfer =
  var a = @[5]
  var dst: Windows = @[]
  takeOne(dst, @[toOpenArray(a)])
  assert dst[0][0] == 5
  dst = @[]
  a.add 6

transfer()

proc readSlice =
  var a = @[8]
  var saved: openArray[int] = []
  block:
    var x: Windows = @[toOpenArray(a)]
    let slice = toOpenArray(x)
    saved = slice[0]
  assert addr(saved[0]) == addr(a[0])

readSlice()

type Writable = seq[MutOpenArray[int]]

func readOnly(x: Writable): Windows = @[toOpenArray(x[0])]

proc convert =
  var a = @[6]
  var x: Writable = @[toMutOpenArray(a)]
  let saved = readOnly(x)
  x = @[]
  assert addr(saved[0][0]) == addr(a[0])

convert()
