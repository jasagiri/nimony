type
  Reader = ref object
    data: openArray[int]
  Callback = proc(): int {.closure.}

proc inner(): Callback {.used.} =
  let a = @[1, 2]
  let r = Reader(data: toOpenArray(a))
  result = proc(): int {.closure.} = r.data[0]

proc forward(r: Reader): Callback {.used.} =
  result = proc(): int {.closure.} = r.data[0]

proc stored(): int {.used.} =
  proc zero(): int = 0
  var cb: Callback = zero
  block:
    let a = @[1, 2]
    let r = Reader(data: toOpenArray(a))
    cb = proc(): int {.closure.} = r.data[1]
  result = cb()

proc fromLocal =
  let a = @[1]
  let r = Reader(data: toOpenArray(a))
  proc hidden(): Reader {.closure.} = r
  discard hidden().data.len

proc hiddenView =
  let a = @[1]
  let r = Reader(data: toOpenArray(a))
  proc hidden(): openArray[int] {.closure.} = r.data
  discard hidden().len

proc leave =
  var saved: Reader = Reader(data: [])
  proc store(x: Reader) {.closure.} = saved = x
  var a = @[1]
  store(Reader(data: toOpenArray(a)))
  a.add 2
  discard saved.data.len

proc leaveField =
  var saved: Reader = Reader(data: [])
  proc store(x: openArray[int]) {.closure.} = saved.data = x
  var a = @[1]
  store(a)
  a.add 2
  discard saved.data.len

proc nested(r: Reader): Callback =
  proc first(): int {.closure.} = r.data[0]
  proc next(): int {.closure.} = first()
  let f = next
  result = f

fromLocal()
hiddenView()
leave()
leaveField()
discard nested(Reader(data: []))
