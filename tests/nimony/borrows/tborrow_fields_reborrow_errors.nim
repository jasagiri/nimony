{.feature: "borrowedFields".}

type
  Writer = object
    item: var int
  Reader = object
    item: lent int

proc overlap() =
  var x = 1
  let r = Reader(item: x)
  let w = Writer(item: x)
  discard r.item

proc exclusive() =
  var x = 1
  let w = Writer(item: x)
  let r = Reader(item: w.item)
  w.item = 2
  discard r.item

overlap()
exclusive()

proc uninitialized() =
  var a: int
  var b: int
  let w = Writer(item: a)
  let r = Reader(item: b)
  discard w.item
  discard r.item

uninitialized()
