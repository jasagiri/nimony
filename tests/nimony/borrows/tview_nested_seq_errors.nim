type
  Windows = seq[openArray[int]]
  Pages = seq[Windows]

proc literal =
  var a = @[1]
  let x: Pages = @[@[toOpenArray(a)]]
  a.add 2
  discard x.len

proc append =
  var x: Pages = @[]
  block:
    var a = @[1]
    let row: Windows = @[toOpenArray(a)]
    x.add row
  discard x.len

proc copy =
  var a = @[1]
  let empty: Windows = @[]
  var x: Pages = @[empty]
  x[0] = @[toOpenArray(a)]
  let y = x
  x = @[]
  a.add 2
  discard y.len

proc escape(): Pages =
  var a = @[1]
  result = @[@[toOpenArray(a)]]

literal()
append()
copy()
discard escape()

proc writeRows =
  var a = @[1]
  let empty: Windows = @[]
  var x: Pages = @[empty]
  for row in x.mitems: row.add toOpenArray(a)
  a.add 2
  discard x.len

proc writeFinally =
  var a = @[1]
  let empty: Windows = @[]
  var x: Pages = @[empty]
  block done:
    try: break done
    finally: x[0].add toOpenArray(a)
  a.add 2
  discard x.len

writeRows()
writeFinally()
