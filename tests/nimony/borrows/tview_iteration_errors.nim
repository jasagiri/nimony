type Reader = object
  data: openArray[int]
func wrap(a: openArray[int]): Reader = Reader(data: a)

proc main =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  for x in wrap(a).data:
    a.add x
  for x in Reader(data: toOpenArray(b)).data:
    b.add x
  for v in [toOpenArray(c)]:
    c.add v.len

main()

type Owner = ref object
  data: seq[int]

proc indirect(r: Owner) =
  for x in wrap(r.data).data:
    discard x

iterator views(a: openArray[int]): openArray[int] =
  yield a
iterator readers(a: openArray[int]): Reader =
  yield wrap(a)

proc mutate =
  var a = @[1]
  var b = @[2]
  for v in views(a): a.add v.len
  for r in readers(b): b.add r.data.len

proc escape(): openArray[int] =
  var a = @[1]
  for r in readers(a): return r.data
  result = []

mutate()
discard escape()

proc savedView =
  var a = @[1]
  var r = wrap(a)
  var saved: openArray[int] = []
  for v in views(r.data):
    saved = v
    r.data = []  # the loop still needs the descriptor
  r.data = []    # now only the underlying storage is borrowed
  a.add 2
  discard saved.len

savedView()

iterator both(x, y: openArray[int]): int =
  yield x[0]
  yield y[0]

iterator head(x, y: openArray[int]): openArray[int] =
  yield x
  discard y[0]

proc resumed =
  var a = @[1]
  var b = @[2]
  for i in both(a, b):
    a.add i
    b.add i
  for v in head(a, b): b.add v.len

resumed()

proc replaceElement =
  var a = @[1]
  var x = [Reader(data: [])]
  for i, item in x.mpairs:
    item = wrap(a)
    break
  a.add 2
  discard x[0].data.len

proc saveLocal =
  var x = [Reader(data: [])]
  block:
    var a = @[1]
    for item in x.mitems:
      item.data = toOpenArray(a)
  discard x[0].data.len

iterator single(r: var Reader): var Reader =
  yield r

proc writeParam(r: var Reader) =
  var a = @[1]
  for item in single(r): item.data = toOpenArray(a)

replaceElement()
saveLocal()

proc replaceDescriptor =
  var a = @[1]
  var x: array[1, openArray[int]] = [[]]
  for item in x.mitems:
    item = toOpenArray(a)  # the original x[0] would stay empty

replaceDescriptor()
