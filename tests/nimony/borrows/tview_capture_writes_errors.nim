proc direct =
  var a = @[1]
  proc grow() {.closure.} = a.add 2
  let v = toOpenArray(a)
  grow()
  discard v.len

proc indirect =
  var data = (a: @[1], b: @[2])
  proc reset() {.closure.} = data.a = @[]
  proc update() {.closure.} = reset()
  let v = toOpenArray(data.a)
  update()
  discard v.len

proc consume(x: sink seq[int]) = discard

proc sinkArg =
  var a = @[1]
  let v = toOpenArray(a)
  proc take() {.closure.} = consume(a)
  take()
  discard v.len

direct()
indirect()
sinkArg()

proc aliasArg =
  var a = @[1]
  proc read(x: openArray[int]) {.closure.} =
    a.add 2
    discard x.len
  read(a)

proc aliasVar =
  var a = @[1]
  proc grow(x: var seq[int]) {.closure.} =
    a.add 2
    x.add 3
  grow(a)

aliasArg()
aliasVar()

proc localName =
  var a = @[1]
  let append = proc() {.closure.} = a.add 2
  let v = toOpenArray(a)
  let f = append
  f()
  discard v.len

localName()

type Task = proc() {.closure.}

proc run(f: Task) = f()
proc runWith(x: openArray[int]; f: Task) =
  f()
  discard x.len

proc callback =
  var a = @[1]
  proc grow() {.closure.} = a.add 2
  runWith(a, grow)
  let v = toOpenArray(a)
  let f = grow
  run(f)
  discard v.len

callback()

proc noop() = discard

proc branch(flag: bool) =
  var a = @[1]
  var f: Task = noop
  if flag: f = proc() {.closure.} = a.add 2
  let v = toOpenArray(a)
  f()
  discard v.len

proc saved =
  var a = @[1]
  var f = proc() {.closure.} = a.add 2
  let g = f
  f = noop
  let v = toOpenArray(a)
  g()
  discard v.len

branch(true)
saved()

proc changed =
  var a = @[1]
  var f: Task = noop
  proc apply() {.closure.} = f()
  f = proc() {.closure.} = a.add 2
  let v = toOpenArray(a)
  apply()
  discard v.len

changed()

proc afterBlock =
  var a = @[1]
  var g: Task = noop
  block:
    var f: Task = noop
    g = proc() {.closure.} = f()
    f = proc() {.closure.} = a.add 2
  let v = toOpenArray(a)
  g()
  discard v.len

afterBlock()

proc risk(flag: bool) {.raises.} =
  if flag: raise IOError

proc afterRaise(flag: bool) =
  var a = @[1]
  var g: Task = noop
  try:
    var f = proc() {.closure.} = a.add 2
    g = proc() {.closure.} = f()
    risk(flag)
    f = noop
  except: discard
  let v = toOpenArray(a)
  g()
  discard v.len

afterRaise(true)
