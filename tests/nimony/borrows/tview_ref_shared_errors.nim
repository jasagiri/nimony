type Reader = ref object
  data: openArray[int]

proc shorter() {.used.} =
  var initial = [1, 2]
  let reader = Reader(data: toOpenArray(initial))
  block:
    let alias = reader
    var local = [3, 4]
    alias.data = toOpenArray(local)
  discard reader.data.len

proc copied() {.used.} =
  var x = @[3, 4]
  var y = @[5, 6]
  var saved = Reader(data: toOpenArray(x))
  block:
    let reader = Reader(data: toOpenArray(x))
    saved = reader
    reader.data = toOpenArray(y)
  y.add 7
  discard saved.data.len

proc maybe(flag: bool) {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  let reader = Reader(data: toOpenArray(a))
  block:
    var other = Reader(data: toOpenArray(a))
    if flag: other = reader
    other.data = toOpenArray(b)
  b.add 5
  discard reader.data.len
