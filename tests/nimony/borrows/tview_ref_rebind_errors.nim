type Reader = ref object
  data: openArray[int]

proc escape(input: openArray[int]): Reader {.used.} =
  var a = [1, 2]
  let r = Reader(data: input)
  r.data = toOpenArray(a)
  result = r

proc resize() {.used.} =
  var a = @[3, 4]
  var b = @[5, 6]
  let r = Reader(data: toOpenArray(a))
  r.data = toOpenArray(b)
  b.add 7
  discard r.data.len

proc intoOuter() {.used.} =
  var a = @[3, 4]
  var r = Reader(data: toOpenArray(a))
  block:
    var b = @[5, 6]
    r[].data = toOpenArray(b)
  discard r.data.len
