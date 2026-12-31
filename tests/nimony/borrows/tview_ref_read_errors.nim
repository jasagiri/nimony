type Reader = ref object
  data: openArray[int]

proc leak(): openArray[int] {.used.} =
  var a = [1,2]
  let r = Reader(data: toOpenArray(a))
  result = r.data

proc leakInline(): openArray[int] {.used.} =
  var b = @[1,2]
  result = Reader(data: toOpenArray(b)).data

proc leakScope() {.used.} =
  var a = @[1,2]
  var v = toOpenArray(a)
  block:
    var d = @[3,4]
    let r = Reader(data: toOpenArray(d))
    v = r.data
  discard v.len

proc leakParam(a:int; r: Reader): openArray[int] {.used.} =
  result = r.data

proc fromCopy(): openArray[int] {.used.} =
  var items = [3,4]
  let r = Reader(data: toOpenArray(items))
  result = r[].data
