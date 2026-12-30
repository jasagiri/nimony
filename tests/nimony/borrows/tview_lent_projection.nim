import std/assertions

type Item = object
  count: int
  data: seq[int]

func first(a: array[1, Item]): lent Item = a[0]
func count(a: array[1, Item]): lent int = first(a).count

proc main() =
  var a = [Item(count: 1, data: @[2])]
  assert count(a) == 1
  block:
    let v = toOpenArray(a)
    assert v[0].data[0] == 2
  block:
    let w = toMutOpenArray(a)
    inc w[0].count
    w[0].data.add 3
  assert first(a).count == 2
  assert first(a).data[1] == 3

main()

func fromView(a: openArray[Item]): lent int = a[0].count
func writable(a: var array[1, Item]): var int = a[0].count

proc results() =
  var a = [Item(count: 1, data: @[])]
  writable(a) = 4
  assert fromView(a) == 4

results()

func viaView(a: var array[1, Item]): lent int =
  let v = toOpenArray(a)
  let w = toOpenArray(v, 0, 0)
  w[^1].count

proc checkAlias() =
  var a = [Item(count: 7, data: @[])]
  assert viaView(a) == 7

checkAlias()

proc viaMutable(a: var array[1, Item]): var int =
  let u = toMutOpenArray(a)
  let w = u
  result = w[0].count

proc writeAlias() =
  var a = [Item(count: 1, data: @[])]
  viaMutable(a) = 9
  assert a[0].count == 9

writeAlias()

func fromSlice(a: openArray[Item]): lent int =
  let u = toOpenArray(a, 0, 0)
  return u[0].count

proc writeSlice(a: MutOpenArray[Item]): var int =
  let u = a
  u[0].count

proc byDescriptor() =
  var a = [Item(count: 4, data: @[])]
  writeSlice(toMutOpenArray(a)) = 7
  assert fromSlice(a) == 7

byDescriptor()

func firstChar(s: string): lent char =
  let v = toOpenArray(s)
  v[0]

func lastChar(s: string): lent char =
  let v = toOpenArray(s, 0, 1)
  v[^1]

assert firstChar("ab") == 'a'
assert lastChar("cd") == 'd'

type Reader = object
  items: openArray[Item]

func fromField(a: var Reader): lent int =
  let u = a.items
  u[0].count

proc readField() =
  var a = [Item(count: 8, data: @[])]
  var r = Reader(items: toOpenArray(a))
  assert fromField(r) == 8

readField()

proc parts(a: var array[2, int]): tuple[left: lent int, right: var int] =
  result = (left: a[0], right: a[1])

proc mixedFields() =
  var a = [3, 5]
  parts(a).right = 6
  inc parts(a).right
  assert parts(a).left == 3
  assert a[1] == 7

mixedFields()

func readTuple(a: openArray[int]): tuple[item: lent int] =
  result = (item: a[0])

assert readTuple([6]).item == 6

func readPart(a: openArray[int]): tuple[item: lent int] =
  let u = toOpenArray(a, 0, 0)
  return (item: u[0])

proc writePart(a: var array[1, int]): tuple[item: var int] =
  let u = toMutOpenArray(a)
  result = (item: u[0])

proc tupleField() =
  var a = [4]
  writePart(a).item = 5
  assert readPart(a).item == 5

tupleField()
