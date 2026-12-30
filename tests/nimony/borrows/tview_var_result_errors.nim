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
