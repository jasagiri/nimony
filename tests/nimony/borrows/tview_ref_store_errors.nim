type
  Reader = ref object
    data: openArray[int]
  Outer = object
    reader: Reader

proc saveLocal(r: Reader) {.used.} =
  var a = [1, 2, 3]
  r.data = toOpenArray(a)

proc saveParam(r: Reader; input: openArray[int]) {.used.} =
  r.data = input

proc saveNested(x: Outer) {.used.} =
  var items = @[1, 2]
  x.reader.data = toOpenArray(items)
