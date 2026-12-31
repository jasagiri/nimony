type Box = object
  data: openArray[int]

proc copyOut =
  var a = @[1]
  var pair = (Box(data: toOpenArray(a)), 2)
  let v = pair[0].data
  pair = (Box(data: []), 0)
  a.add 2
  discard v.len

proc local(): openArray[int] =
  var a = @[1]
  let box = Box(data: toOpenArray(a))
  result = box.data

proc later(i: int; b: Box): openArray[int] = b.data

copyOut()
discard local()
discard later(0, Box(data: [1]))
