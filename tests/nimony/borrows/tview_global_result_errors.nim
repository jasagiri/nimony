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
