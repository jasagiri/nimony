{.feature: "ownedRefs".}
import std/borrowed

type Reader = ref object
  sample: Borrowed[int]

proc readFirst(source: openArray[int]): owned Reader {.noinline.} =
  Reader(sample: source.borrowAt(0))

proc held =
  var a = @[11, 12]
  var b = @[21, 22]
  let owner = readFirst(a)
  let alias: Reader = owner
  a.add 13
  discard alias.sample.get
  alias.sample = b.borrowAt(1)
  b.add 23
  discard owner.sample.get

held()

# A conditional alias may point to either cell at the store.
proc conditional(flag: bool) =
  var a = @[11, 12]
  var b = @[21, 22]
  var c = @[31, 32]
  let owner = readFirst(a)
  let other = readFirst(c)
  var alias: Reader = owner
  if flag: alias = other
  alias.sample = b.borrowAt(1)
  a.add 13
  c.add 33
  b.add 23
  discard alias.sample.get
conditional(false)
