type Windows = seq[openArray[int]]

proc append =
  var a = @[1]
  var x: Windows = @[]
  x.add toOpenArray(a)
  a.add 2
  discard x.len

proc copy =
  var a = @[1]
  var x: Windows = @[]
  x.add toOpenArray(a)
  let y = x
  x = @[]
  a.add 2
  discard y.len

proc keepLocal =
  var x: Windows = @[]
  block:
    var a = @[1]
    x.add toOpenArray(a)
  discard x.len

proc writeParam(x: var Windows) =
  var a = @[1]
  x.add toOpenArray(a)

proc returnLocal(): Windows =
  var a = @[1]
  var x: Windows = @[]
  x.add toOpenArray(a)
  return x

proc byIndex =
  var a = @[1]
  let empty: openArray[int] = []
  var x = @[empty]
  x[0] = toOpenArray(a)
  a.add 2
  discard x.len

append()
copy()
keepLocal()
discard returnLocal()
byIndex()

proc construct =
  var a = @[1]
  var b = @[2]
  var x = @[toOpenArray(a)]
  let y = newSeqOf(2, toOpenArray(b))
  a.add 3
  b.add 4
  discard x.len + y.len

proc literal(): Windows =
  var a = @[1]
  return @[toOpenArray(a)]

proc pack(v: openArray[int]): Windows =
  result = @[]
  result.add v

proc call =
  var a = @[1]
  let x = pack(a)
  a.add 2
  discard x.len

construct()
discard literal()
call()
