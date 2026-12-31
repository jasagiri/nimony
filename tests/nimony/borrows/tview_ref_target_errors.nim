type Reader = ref object
  data: openArray[int]

proc store(target: Reader) {.used.} =
  var a = [1, 2]
  var alias = target
  alias.data = toOpenArray(a)

proc conditional(target: Reader; flag: bool) {.used.} =
  var b = @[3, 4]
  var alias = Reader(data: toOpenArray(b))
  if flag:
    alias = target
  alias.data = toOpenArray(b)

proc saved(target: Reader) {.used.} =
  var c = @[5, 6]
  var current = target
  let alias = current
  current = Reader(data: toOpenArray(c))
  alias.data = toOpenArray(c)

proc loop(target: Reader; count: int) {.used.} =
  var d = @[1]
  var alias = Reader(data: toOpenArray(d))
  for i in 0 ..< count:
    alias.data = toOpenArray(d)
    alias = target
