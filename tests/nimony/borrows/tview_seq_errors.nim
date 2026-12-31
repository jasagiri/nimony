type Windows = seq[openArray[int]]

proc append =
  var a = @[1]
  var x: Windows = @[]
  x.add toOpenArray(a)
  a.add 2
  discard x.len

proc copy =
  var a = @[1]
  var x: Windows = @[]
  x.add toOpenArray(a)
  let y = x
  x = @[]
  a.add 2
  discard y.len

proc keepLocal =
  var x: Windows = @[]
  block:
    var a = @[1]
    x.add toOpenArray(a)
  discard x.len

proc writeParam(x: var Windows) =
  var a = @[1]
  x.add toOpenArray(a)

proc returnLocal(): Windows =
  var a = @[1]
  var x: Windows = @[]
  x.add toOpenArray(a)
  return x

proc byIndex =
  var a = @[1]
  let empty: openArray[int] = []
  var x = @[empty]
  x[0] = toOpenArray(a)
  a.add 2
  discard x.len

append()
copy()
keepLocal()
discard returnLocal()
byIndex()

proc construct =
  var a = @[1]
  var b = @[2]
  var x = @[toOpenArray(a)]
  let y = newSeqOf(2, toOpenArray(b))
  a.add 3
  b.add 4
  discard x.len + y.len

proc literal(): Windows =
  var a = @[1]
  return @[toOpenArray(a)]

proc pack(v: openArray[int]): Windows =
  result = @[]
  result.add v

proc call =
  var a = @[1]
  let x = pack(a)
  a.add 2
  discard x.len

construct()
discard literal()
call()

type Reader = object
  data: openArray[int]

proc throughField =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  var x = @[Reader(data: [])]
  x[0].data = toOpenArray(a)
  a.add 4
  block:
    let v = toMutOpenArray(x)
    v[0].data = toOpenArray(b)
  b.add 5
  for r in x.mitems:
    r.data = toOpenArray(c)
  c.add 6
  discard x.len

throughField()

func parts(a: array[1, int]): Windows =
  result = @[toOpenArray(a)]

proc mutateArray =
  var a = [3]
  let x = parts(a)
  a = [4]
  discard x.len

proc saveArray =
  var x: Windows = @[]
  block:
    var a = [3]
    x = parts(a)
  discard x.len

proc temporary(): Windows =
  return parts([3])

proc fromSink(a: sink array[1, int]): Windows =
  return parts(a)

mutateArray()
saveArray()
discard temporary()
discard fromSink([3])

func duplicate(x: Windows): Windows = x
func wrap(x: Windows): seq[openArray[openArray[int]]] =
  result = @[toOpenArray(x)]

proc copiedView =
  var a = @[1]
  var x: Windows = @[toOpenArray(a)]
  let y = duplicate(x)
  x = @[]
  a.add 2
  discard y.len

proc descriptorSlots =
  var a = @[1]
  var x: Windows = @[toOpenArray(a)]
  let y = wrap(x)
  x = @[]
  discard y.len

copiedView()
descriptorSlots()

proc throughVar(x: var Windows): Windows = x

proc copiedThroughVar =
  var a = @[1]
  var x: Windows = @[toOpenArray(a)]
  let y = throughVar(x)
  x = @[]
  a.add 2
  discard y.len

copiedThroughVar()

proc readElement =
  var a = @[1]
  var x: Windows = @[toOpenArray(a)]
  let saved = x[0]
  x = @[]
  a.add 2
  discard saved.len

readElement()

proc takeOne(dst: var Windows; src: sink Windows) = dst.add src[0]

proc transfer =
  var a = @[1]
  var dst: Windows = @[]
  block:
    var src: Windows = @[toOpenArray(a)]
    takeOne(dst, src)
  a.add 2
  discard dst.len

proc storeAndRaise(dst: var Windows; src: sink Windows) {.raises.} =
  dst.add src[0]
  raise IOError

proc failedTransfer =
  var a = @[1]
  var dst: Windows = @[]
  try: storeAndRaise(dst, @[toOpenArray(a)])
  except: discard
  a.add 2
  discard dst.len

proc nestedStore =
  var a = @[1]
  let empty: Windows = @[]
  var dst = [empty]
  block:
    let view = toMutOpenArray(dst)
    view[0] = @[toOpenArray(a)]
  a.add 2
  discard dst.len

transfer()
failedTransfer()
nestedStore()

proc readSlice =
  var a = @[1]
  var x: Windows = @[toOpenArray(a)]
  var saved: openArray[int] = []
  block:
    let slice = toMutOpenArray(x)
    saved = slice[0]
  x = @[]
  a.add 2
  discard saved.len

proc readRow =
  var a = @[1]
  var x = @[@[toOpenArray(a)]]
  let row = toOpenArray(x)[0]
  x = @[]
  a.add 2
  discard row.len

readSlice()
readRow()

type Writable = seq[MutOpenArray[int]]

func readOnly(x: Writable): openArray[int] = x[0]

proc convert =
  var a = @[1]
  var x: Writable = @[toMutOpenArray(a)]
  let saved = readOnly(x)
  x = @[]
  a.add 2
  discard saved.len

convert()
