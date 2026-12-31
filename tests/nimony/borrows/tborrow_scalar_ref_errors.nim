import std/borrowed

type Reader = ref object
  sample: Borrowed[int]

proc held =
  var a = @[11, 12]
  var b = @[21, 22]
  let r = Reader(sample: a.borrowAt(0))
  let alias = r
  a.add 13
  discard alias.sample.get
  alias.sample = b.borrowAt(1)
  b.add 23
  discard r.sample.get

held()
