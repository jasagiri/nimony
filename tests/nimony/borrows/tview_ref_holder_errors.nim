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

proc clear(a: var seq[int]): int =
  a.setLen 0
  result = 0

proc show(w: Holder; n: int) = discard w.r.data.len + n

proc mix(t: Pair) = t.y.data = t.x.data

proc inner(w: Holder): Reader = w.r

proc returned(): Holder {.used.} =
  var a = @[1]
  result = Holder(r: Reader(data: toOpenArray(a)))

proc listed(): seq[Reader] {.used.} =
  var a = @[1]
  result = @[Reader(data: toOpenArray(a))]

proc paired(): (Reader, int) {.used.} =
  var a = @[1]
  result = (Reader(data: toOpenArray(a)), 7)

proc fixed(): array[1, Reader] {.used.} =
  var a = @[1]
  result = [Reader(data: toOpenArray(a))]

proc linked(): Outer {.used.} =
  var a = @[1]
  result = Outer(inner: Reader(data: toOpenArray(a)))

proc choice(): Choice {.used.} =
  var a = @[1]
  result = Choice(k: true, r: Reader(data: toOpenArray(a)))

proc throughField() {.used.} =
  var a = @[1]
  var w = Holder(r: Reader(data: []))
  w.r.data = toOpenArray(a)
  a.add 2
  discard w.r.data.len

proc throughElement() {.used.} =
  var a = @[1]
  var rs = @[Reader(data: [])]
  rs[0].data = toOpenArray(a)
  a.add 2
  discard rs[0].data.len

proc throughRef() {.used.} =
  var a = @[1]
  let o = Outer(inner: Reader(data: []))
  o.inner.data = toOpenArray(a)
  a.add 2
  discard o.inner.data.len

proc iterated() {.used.} =
  var a = @[1]
  let rs = @[Reader(data: toOpenArray(a))]
  for q in rs:
    a.add 2
    discard q.data.len

proc argumentOrder() {.used.} =
  var a = @[1]
  show(Holder(r: Reader(data: toOpenArray(a))), clear(a))

proc swapped() {.used.} =
  var a = @[1]
  var b = @[2]
  var w1 = Holder(r: Reader(data: toOpenArray(a)))
  var w2 = Holder(r: Reader(data: toOpenArray(b)))
  swap(w1, w2)
  b.add 2
  discard w1.r.data.len

proc aliasOfField() {.used.} =
  var a = @[1]
  var w = Holder(r: Reader(data: []))
  block:
    let q = w.r
    q.data = toOpenArray(a)
  a.add 2
  discard w.r.data.len

proc aliasOfElement() {.used.} =
  var a = @[1]
  var rs = @[Reader(data: [])]
  block:
    let q = rs[0]
    q.data = toOpenArray(a)
  a.add 2
  discard rs[0].data.len

proc storedLater() {.used.} =
  var a = @[1]
  var w = Holder(r: Reader(data: []))
  block:
    let r = Reader(data: [])
    w = Holder(r: r)
    r.data = toOpenArray(a)
  a.add 2
  discard w.r.data.len

proc addedLater() {.used.} =
  var a = @[1]
  var rs: seq[Reader] = @[]
  block:
    let r = Reader(data: [])
    rs.add r
    r.data = toOpenArray(a)
  a.add 2
  discard rs[0].data.len

proc assignedLater() {.used.} =
  var a = @[1]
  var w = Holder(r: Reader(data: []))
  block:
    let r = Reader(data: [])
    w.r = r
    r.data = toOpenArray(a)
  a.add 2
  discard w.r.data.len

proc loopVariable() {.used.} =
  var a = @[1]
  var rs = @[Reader(data: [])]
  for q in rs:
    q.data = toOpenArray(a)
  a.add 2
  discard rs[0].data.len

proc swappedRefs() {.used.} =
  var a = @[1]
  var r1 = Reader(data: [])
  block:
    var r2 = Reader(data: toOpenArray(a))
    swap(r1, r2)
  a.add 2
  discard r1.data.len

proc swappedHolders() {.used.} =
  var a = @[1]
  var w1 = Holder(r: Reader(data: []))
  block:
    var w2 = Holder(r: Reader(data: []))
    swap(w1, w2)
    w1.r.data = toOpenArray(a)
  a.add 2
  discard w1.r.data.len

proc aliasOfRef() {.used.} =
  var a = @[1]
  let r = Reader(data: [])
  block:
    let w = Holder(r: r)
    w.r.data = toOpenArray(a)
  a.add 2
  discard r.data.len

proc mixedByCall() {.used.} =
  var a = @[1]
  var t = Pair(x: Reader(data: toOpenArray(a)), y: Reader(data: []))
  mix(t)
  t.x = Reader(data: [])
  a.add 2
  discard t.y.data.len

proc aliasOfOuter() {.used.} =
  var a = @[1]
  let o = Outer(inner: Reader(data: []))
  block:
    let r = Reader(data: [])
    let p = o
    p.inner = r
    r.data = toOpenArray(a)
  a.add 2
  discard o.inner.data.len

proc copiedField() {.used.} =
  var a = @[1]
  var t = Pair(x: Reader(data: []), y: Reader(data: []))
  t.x = Reader(data: toOpenArray(a))
  t.y = t.x
  t.x = Reader(data: [])
  a.add 2
  discard t.y.data.len

proc arrayElement() {.used.} =
  var a = @[1]
  var arr = [Reader(data: []), Reader(data: [])]
  arr[1] = Reader(data: toOpenArray(a))
  a.add 2
  discard arr[1].data.len

proc keepField(w: Holder) {.used.} =
  var a = @[1]
  w.r.data = toOpenArray(a)

proc keepAlias(w: Holder) {.used.} =
  var a = @[1]
  let q = inner(w)
  q.data = toOpenArray(a)

proc keepEach(rs: seq[Reader]) {.used.} =
  var a = @[1]
  for q in rs: q.data = toOpenArray(a)

proc keepCopy(w: Holder) {.used.} =
  var a = @[1]
  var rs = @[w.r]
  rs[0].data = toOpenArray(a)

proc cross(w: var Holder; v: openArray[int]) {.used.} = w.r.data = v
