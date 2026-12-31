# A second counted handle aliases the same descriptor. Rebinding it
# through a stable alias releases the old source of a plain ref.
import std/[borrowed, syncio]

type Reader = ref object
  sample: Borrowed[int]

proc readFirst(source: openArray[int]): Reader {.noinline.} =
  Reader(sample: source.borrowAt(0))

proc run =
  var a = @[11, 12]
  var b = @[21, 22]
  block:
    let r = readFirst(a)
    let alias = r
    echo alias.sample.get
    alias.sample = b.borrowAt(1)
    a.add 13
    echo r.sample.get
  b.add 23
  echo a.len, " ", b.len

run()
