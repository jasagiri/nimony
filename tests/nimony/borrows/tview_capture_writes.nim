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
