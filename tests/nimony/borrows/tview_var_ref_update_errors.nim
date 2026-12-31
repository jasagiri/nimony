type Reader = ref object
  data: openArray[int]

proc maybeRebound(flag: bool) {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  var c = @[5, 6]
  let original = Reader(data: toOpenArray(a))
  block:
    var alias = original
    if flag: alias = Reader(data: toOpenArray(b))
    alias.data = toOpenArray(c)
  a.add 7
  discard original.data.len

proc twoSnapshots() {.used.} =
  var x = @[1, 2]
  var y = @[3, 4]
  var z = @[5, 6]
  var selected = Reader(data: toOpenArray(x))
  let before = selected
  selected = Reader(data: toOpenArray(y))
  let after = selected
  after.data = toOpenArray(z)
  x.add 7
  discard before.data.len

proc maybeReboundRoot(flag: bool) {.used.} =
  var p = @[1, 2]
  var q = @[3, 4]
  var t = @[5, 6]
  var active = Reader(data: toOpenArray(p))
  let alias = active
  if flag: active = Reader(data: toOpenArray(q))
  active.data = toOpenArray(t)
  p.add 7
  discard alias.data.len
