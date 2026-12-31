# Ownership of the heap cell is separate from the lifetime of the
# sequence whose element the cell observes.
{.feature: "ownedRefs".}
import std/[borrowed, syncio]

type Reader = ref object
  sample: Borrowed[int]

proc readFirst(source: openArray[int]): owned Reader {.noinline.} =
  Reader(sample: source.borrowAt(0))

proc run =
  var a = @[11, 12]
  var b = @[21, 22]
  block:
    let owner = readFirst(a)
    let alias: Reader = owner
    echo alias.sample.get
    alias.sample = b.borrowAt(1)
    echo owner.sample.get
    a.add 13
  b.add 23
  echo a.len, " ", b.len

run()
