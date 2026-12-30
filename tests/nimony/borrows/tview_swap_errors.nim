type Reader = object
  data: openArray[int]

proc rebind() =
  var a = @[1]
  var b = @[2]
  var x = Reader(data: toOpenArray(a))
  block:
    var y = Reader(data: toOpenArray(b))
    swap(x, y)
  b.add 3
  discard x

proc escape() =
  var x: seq[openArray[int]] = @[]
  block:
    var b = @[2]
    var y = @[toOpenArray(b)]
    swap(x, y)
  discard x

proc indirect() =
  var a = @[1]
  var b = @[2]
  var x = Reader(data: toOpenArray(a))
  var y = Reader(data: toOpenArray(b))
  let exchange = swap[Reader]
  exchange(x, y)
  y = Reader(data: [])
  b.add 3
  discard x

rebind()
escape()
indirect()
