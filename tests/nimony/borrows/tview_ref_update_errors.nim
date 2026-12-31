type Reader = ref object
  data: openArray[int]

proc optional(flag: bool) {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  let r = Reader(data: toOpenArray(a))
  let alias = r
  if flag:
    alias.data = toOpenArray(b)
  a.add 5
  discard r.data.len

proc maybeOther(flag: bool) {.used.} =
  var x = @[1, 2]
  var y = @[3, 4]
  var z = @[5, 6]
  let r = Reader(data: toOpenArray(x))
  block:
    var other = Reader(data: toOpenArray(y))
    if flag: other = r
    other.data = toOpenArray(z)
  x.add 7
  discard r.data.len
