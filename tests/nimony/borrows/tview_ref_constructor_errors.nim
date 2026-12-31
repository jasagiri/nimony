type Reader = ref object
  data: openArray[int]

proc direct(): Reader {.used.} =
  var a = [1, 2]
  result = Reader(data: toOpenArray(a))

proc copy(): Reader {.used.} =
  var b = @[3, 4]
  let r = Reader(data: toOpenArray(b))
  let alias = r
  result = alias

proc viaBlock(x: Reader) {.used.} =
  var r = x
  block:
    var c = [5, 6]
    r = Reader(data: toOpenArray(c))
  discard r.data.len

proc resize() {.used.} =
  var d = @[7, 8]
  let r = Reader(data: toOpenArray(d))
  d.add 9
  discard r.data.len
