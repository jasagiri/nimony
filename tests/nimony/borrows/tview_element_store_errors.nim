type Reader = object
  data: openArray[int]

proc local =
  var x = [Reader(data: [])]
  block:
    var a = @[1]
    let v = toMutOpenArray(x)
    v[0].data = toOpenArray(a)
  discard x[0].data.len

proc incoming(x: MutOpenArray[Reader]) =
  var a = @[1]
  x[0].data = toOpenArray(a)

proc branch(flag: bool) =
  var a = @[1]
  var x = [Reader(data: [])]
  var y = [Reader(data: [])]
  block:
    var v = toMutOpenArray(x)
    if flag: v = toMutOpenArray(y)
    v[0].data = toOpenArray(a)
  x[0].data = []
  a.add 2  # y might still refer to a
  y[0].data = []
  a.add 3

local()
branch(true)

proc cleanup =
  var a = @[1]
  var x = [Reader(data: [])]
  let v = toMutOpenArray(x)
  block done:
    try: break done
    finally: v[0].data = toOpenArray(a)
  a.add 2
  discard x[0].data.len

cleanup()

proc localElement =
  var x: array[1, openArray[int]] = [[]]
  block:
    var a = @[1]
    let v = toMutOpenArray(x)
    v[0] = toOpenArray(a)
  discard x[0].len

type Window = MutOpenArray[Reader]
proc store(v: Window; item: sink Reader) {.raises.} =
  v[0] = item
  raise IOError

proc onRaise =
  var a = @[1]
  var x = [Reader(data: [])]
  try:
    store(toMutOpenArray(x), Reader(data: toOpenArray(a)))
    x[0].data = []
  except:
    a.add 2
  x[0].data = []
  a.add 3

localElement()
onRaise()
