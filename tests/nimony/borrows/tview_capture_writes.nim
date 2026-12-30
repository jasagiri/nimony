import std/assertions

proc withinScope =
  var a = @[1]
  proc grow() {.closure.} = a.add 2
  grow()
  block:
    let v = toOpenArray(a)
    assert v.len == 2
    assert addr(v[0]) == addr(a[0])
  grow()
  assert a.len == 3

proc siblings =
  var data = (a: @[1], b: @[2])
  proc grow() {.closure.} = data.b.add 3
  let v = toOpenArray(data.a)
  grow()
  assert v[0] == 1
  assert data.b.len == 2

withinScope()
siblings()

proc separate =
  var a = @[1]
  let b = @[2]
  proc append(x: openArray[int]) {.closure.} = a.add x[0]
  append(b)
  assert a[1] == 2

separate()

proc localName =
  var a = @[1]
  let append = proc() {.closure.} = a.add 2
  let f = append
  f()
  let v = toOpenArray(a)
  assert v[1] == 2

localName()

proc run(f: proc() {.closure.}) = f()

proc callback =
  var a = @[1]
  proc grow() {.closure.} = a.add 2
  run(grow)
  let v = toOpenArray(a)
  assert v.len == 2

callback()

proc noop() = discard

proc rebound(flag: bool) =
  var a = @[1]
  var f = proc() {.closure.} = a.add 2
  a.add 3
  if flag: f = noop
  else: f = noop
  let v = toOpenArray(a)
  f()
  assert v.len == 2

rebound(true)
rebound(false)

proc changed =
  var a = @[1]
  var f = proc() {.closure.} = a.add 2
  proc apply() {.closure.} = f()
  f = noop
  let v = toOpenArray(a)
  apply()
  assert v.len == 1

changed()

proc saved =
  var a = @[1]
  var g: proc() {.closure.} = noop
  block:
    var f = proc() {.closure.} = a.add 2
    g = proc() {.closure.} = f()
    f = noop
  let v = toOpenArray(a)
  g()
  assert v.len == 1

saved()
