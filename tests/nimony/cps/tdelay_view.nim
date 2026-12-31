import std/assertions

proc read(x: openArray[int]) {.passive.} =
  assert x.len == 2
  assert x[1] == 5

proc owned(x: sink seq[int]) {.passive.} =
  read(x)

proc driver() {.passive.} =
  var c: Continuation
  block:
    var a = @[4, 5]
    read(a)
    c = delay(owned(a))
  complete(c)

driver()

proc syncRead(x: seq[int]) {.passive.} =
  let v = toOpenArray(x)
  proc first() {.passive, closure.} = assert v[0] == 3
  let f = first
  first()
  f()

syncRead(@[3])
