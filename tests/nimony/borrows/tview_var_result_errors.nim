type Reader = object
  data: openArray[int]

proc pick(r: var Reader): var Reader = r

proc local =
  var x = Reader(data: [])
  block:
    var a = @[1]
    pick(x) = Reader(data: toOpenArray(a))
  discard x.data.len

proc saved =
  var a = @[1]
  var x = [Reader(data: []), Reader(data: [])]
  pick(pick(x[0])).data = toOpenArray(a)
  let v = x[0].data
  x[0].data = []
  a.add 2
  discard v.len

local()
saved()

proc first[T](values: var array[1, T]): var T = values[0]

proc temporary =
  var a = @[1]
  var x: array[1, openArray[int]] = [[]]
  first(x) = toOpenArray(a)
  let v = toMutOpenArray(x)
  (v[0]) = toOpenArray(a)  # calls [], unlike v[0] = ... which calls []=

temporary()
