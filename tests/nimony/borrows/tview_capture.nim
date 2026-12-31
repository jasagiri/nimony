import std/assertions

type Reader = proc(): int {.closure.}

proc useNow(a: openArray[int]): int =
  proc first(): int {.closure.} = a[0]
  let f = first
  result = f() + first()

proc keepOwner(): Reader =
  let data = @[7]
  result = proc(): int {.closure.} = data[0]

proc main =
  var a = @[2]
  assert useNow(a) == 4
  a.add 3
  block:
    let view = toOpenArray(a)
    let f = proc(): int {.closure.} = view[1]
    assert f() == 3
  a.add 4
  let saved = keepOwner()
  assert saved() == 7

main()

proc fromInput =
  let data = @[3]
  let limit = toOpenArray(data)
  proc head(x: openArray[int]): openArray[int] {.closure.} =
    assert x.len <= limit.len
    result = x
  var a = @[8]
  let v = head(a)
  assert addr(v[0]) == addr(a[0])

fromInput()

proc clearCaptured =
  var a = @[2]
  var v = toOpenArray(a)
  proc reset() {.closure.} = v = []
  reset()
  assert v.len == 0

clearCaptured()

proc updateNow(x: var int) =
  proc update() {.closure.} = x = x + 1
  update()

proc keepCopy(x: var int): Reader =
  let copy = x
  result = proc(): int {.closure.} = copy

proc run =
  var a = 5
  let saved = keepCopy(a)
  updateNow(a)
  assert a == 6
  assert saved() == 5

run()
