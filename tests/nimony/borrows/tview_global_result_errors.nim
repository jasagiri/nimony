type Reader = object
  data: openArray[int]

var storage {.threadvar.}: seq[int]
var current {.threadvar.}: Reader

proc hidden(): openArray[int] =
  return toOpenArray(storage)

proc unrelated(a: seq[int]): Reader =
  result = Reader(data: toOpenArray(storage))

proc field(): openArray[int] =
  result = current.data

iterator views(): openArray[int] {.sideEffect.} =
  yield toOpenArray(storage)

proc main =
  let v = hidden()
  storage.add 1
  discard v.len
  discard unrelated(storage)
  discard field()
  for p in views(): discard p.len

main()

proc store(r: var Reader) =
  r.data = toOpenArray(storage)

proc output(r: out Reader) =
  r = current

proc element(v: MutOpenArray[Reader]) =
  v[0].data = toOpenArray(storage)
