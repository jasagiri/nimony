type Item = object
  count: int
  data: seq[int]

func first(a: array[1, Item]): lent Item = a[0]
proc change(x: var int) = x = 1

proc main() =
  var a = [Item(count: 1, data: @[2])]
  first(a).count = 2
  inc first(a).count
  change(first(a).count)
  first(a).data.add 3
  let v = toOpenArray(a)
  v[0].count = 3
  v[0].data[0] = 4

main()

func field(a: var array[1, Item]): var int {.used.} = first(a).count
func fromView(a: openArray[Item]): var int {.used.} = a[0].count

func fromCopy(a: var array[1, Item]): lent int {.used.} =
  let copy = a
  let v = toOpenArray(copy)
  v[0].count

func fromSecond(a, b: var array[1, Item]): lent int {.used.} =
  let v = toOpenArray(b)
  v[0].count

proc fromReadonly(a: var array[1, Item]): var int {.used.} =
  let u = toOpenArray(a)
  u[0].count

proc fromLocal(a: var array[1, Item]): var int {.used.} =
  var copy = a
  let u = toMutOpenArray(copy)
  u[0].count

func otherSlice(a, b: openArray[Item]): lent int {.used.} =
  let u = toOpenArray(b, 0, 0)
  u[0].count

proc otherWritable(a, b: MutOpenArray[Item]): var int {.used.} =
  let u = b
  return u[0].count

func fromStringCopy(s: string): lent char {.used.} =
  let copy = s
  let u = toOpenArray(copy)
  u[0]

type Reader = object
  items: openArray[Item]

func otherField(a, b: var Reader): lent int {.used.} =
  let u = b.items
  u[0].count

proc parts(a: var array[2, int]): tuple[left: lent int, right: var int] =
  result = (left: a[0], right: a[1])

proc readOnlyField(a: var array[2, int]) {.used.} =
  parts(a).left = 5
  inc parts(a).left

func readTuple(a: openArray[int]): tuple[item: lent int] =
  result = (item: a[0])

proc writeTuple(a: var array[1, int]) {.used.} =
  readTuple(a).item = 1

func localTuple(a: openArray[int]): tuple[item: lent int] {.used.} =
  let x = [1]
  return (item: x[0])

func wrongTuple(a, b: openArray[int]): tuple[item: lent int] {.used.} =
  let u = toOpenArray(b, 0, 0)
  return (item: u[0])

proc readonlyTuple(a: var array[1, int]): tuple[item: var int] {.used.} =
  let u = toOpenArray(a)
  result = (item: u[0])

func fromTemporary(a: var seq[int]): lent int {.used.} =
  let u = toOpenArray(@[a[0]])
  u[0]

func fromSink(a: sink seq[int]): lent int {.used.} =
  let u = toOpenArray(a)
  u[0]

proc rebound(a, b: var seq[int]): var int {.used.} =
  var u = toMutOpenArray(a)
  u = toMutOpenArray(b)
  let part = toMutOpenArray(u, 0, 0)
  part[0]

func uncertain(a, b: var seq[int]; pick: bool): lent int {.used.} =
  let u = if pick: toOpenArray(a) else: toOpenArray(b)
  u[0]
