import std/borrowed

type Sample = object
  value: int

proc readOnly =
  var items = [Sample(value: 1)]
  let b = borrowAt(items, 0)
  b.get.value = 2

readOnly()
