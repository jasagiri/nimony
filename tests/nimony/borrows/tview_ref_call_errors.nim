type Reader = ref object
  data: openArray[int]

proc wrap(input: openArray[int]): Reader =
  Reader(data: input)

proc wrapArray(input: array[2, int]): Reader =
  Reader(data: toOpenArray(input))

proc wrapSeq(input: seq[int]): Reader =
  Reader(data: toOpenArray(input))

proc keep(r: Reader): Reader = r

proc make(): Reader {.used.} =
  var a = [1, 2]
  result = wrap(toOpenArray(a))

proc makeArray(): Reader {.used.} =
  var b = [1, 2]
  result = wrapArray(b)

proc mutate() {.used.} =
  var c = @[3, 4]
  let r = wrapSeq(c)
  c.add 5
  discard r.data.len

proc resizeAfterCopy() {.used.} =
  var d = @[5, 6]
  let alias = keep(Reader(data: toOpenArray(d)))
  d.add 7
  discard alias.data.len

proc second(dummy: int; r: Reader): Reader {.used.} =
  result = r
