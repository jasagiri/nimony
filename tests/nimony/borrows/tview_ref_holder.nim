import std/assertions

type
  Reader = ref object
    data: openArray[int]
  Holder = object
    r: Reader
  Pair = object
    x, y: Reader
  Outer = ref object
    inner: Reader
  Choice = object
    case k: bool
    of true: r: Reader
    of false: n: int

proc size(w: Holder): int = w.r.data.len
proc wrap(r: Reader): Holder = Holder(r: r)
proc inner(w: Holder): Reader = w.r
proc first(rs: seq[Reader]): Reader = rs[0]

proc collect(a: seq[int]): seq[Reader] =
  result = @[]
  result.add Reader(data: toOpenArray(a))

proc clearAll(rs: var seq[Reader]) =
  for i in 0 ..< rs.len: rs[i].data = []

proc main() =
  var a = @[1, 2]
  var b = @[3]
  block:
    let w = Holder(r: Reader(data: toOpenArray(a)))
    assert size(w) == 2
    assert inner(w).data[1] == 2
    assert first(@[w.r]).data.len == 2
  a.add 5
  block:
    # Replacing the whole holder ends what it borrowed.
    var w = Holder(r: Reader(data: toOpenArray(a)))
    let old = w.r.data.len
    w = wrap(Reader(data: toOpenArray(b)))
    a.add 6
    assert old + w.r.data.len == 4
  block:
    # A ref read from a seq does not borrow the seq.
    var rs = collect(b)
    let q = rs[0]
    rs.add q
    rs[1] = q
    assert rs.len == 2 and rs[1].data[0] == 3
    clearAll rs
    assert q.data.len == 0
  block:
    let c = Choice(k: true, r: Reader(data: toOpenArray(b)))
    let d = c
    case d.k
    of true: assert d.r.data[0] == 3
    of false: assert false
  block:
    # The copy a type-bound hook makes is checked at the assignment.
    var c = Choice(k: false, n: 1)
    c = Choice(k: true, r: Reader(data: toOpenArray(b)))
    assert c.k
  b.add 4
  assert a.len + b.len == 6

main()
