type
  Reader = ref object
    data: openArray[int]
  View = object
    data: openArray[int]

proc clear(a: var seq[int]): int =
  a.setLen 0
  result = 0

proc size(r: Reader; n: int): int = r.data.len + n
proc size(x: openArray[int]; n: int): int = x.len + n
proc whole(v: View): openArray[int] = v.data

proc sameCall(c: bool) {.used.} =
  var a = @[1]
  var b = @[2]
  discard size(if c: Reader(data: toOpenArray(a)) else: Reader(data: toOpenArray(b)), clear(a))

proc forwarded(c: bool) {.used.} =
  var a = @[1]
  var b = @[2]
  discard size(whole(if c: View(data: toOpenArray(a)) else: View(data: toOpenArray(b))), clear(a))

proc kept(c: bool) {.used.} =
  var a = @[1]
  var b = @[2]
  let v = if c: toOpenArray(a) else: toOpenArray(b)
  a.add 1
  discard v.len

proc keptPart(c: bool) {.used.} =
  var a = @[1]
  var b = @[2]
  let v = whole(if c: View(data: toOpenArray(a)) else: View(data: toOpenArray(b)))
  b.add 1
  discard v.len

proc iterated(c: bool) {.used.} =
  var a = @[1]
  var b = @[2]
  for x in (if c: toOpenArray(a) else: toOpenArray(b)):
    a.add x
