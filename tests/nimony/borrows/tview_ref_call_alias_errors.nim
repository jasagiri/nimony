type Reader = ref object
  data: openArray[int]

proc read(a: openArray[int]): Reader {.noinline.} =
  Reader(data: a)

proc itself(r: Reader): Reader {.noinline.} = r

proc throughRead() {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  let r = read(toOpenArray(a))
  block:
    let alias = r
    alias.data = toOpenArray(b)
  b.add 6
  discard r.data.len

proc throughItself() {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  let r = Reader(data: toOpenArray(a))
  block:
    let alias = itself(r)
    alias.data = toOpenArray(b)
  b.add 6
  discard r.data.len

proc nested() {.used.} =
  var x = @[1, 2]
  var y = @[3, 4]
  let r = read(toOpenArray(x))
  block:
    let alias = itself(itself(r))
    alias.data = toOpenArray(y)
  y.add 5
  discard r.data.len
