{.feature: "borrowedFields".}

type Writer[T] = object
  item: var T

proc escape(): Writer[int] =
  var x = 1
  let w = Writer[int](item: x)
  result = w

proc restricted() =
  var x = 1
  let w = Writer[int](item: x)
  discard x
  x = 2
  let other = Writer[int](item: x)
  let copy = w
  discard other.item
  discard copy.item
  proc capture() {.closure.} =
    discard w.item
  capture()

proc unsupported() =
  let fixed = 1
  let first = Writer[int](item: fixed)
  var x = 2
  var second = Writer[int](item: x)
  discard Writer[int](item: x)
  var s = @[1]
  let third = Writer[seq[int]](item: s)
  discard first.item
  discard second.item
  discard third.item

proc captured() =
  var x = 1
  proc nested() {.closure.} =
    inc x
  let w = Writer[int](item: x)
  nested()
  discard w.item

discard escape()
restricted()
unsupported()
captured()
