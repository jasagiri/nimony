import std/assertions

type
  Windows = seq[openArray[int]]
  Pages = seq[Windows]

proc main =
  var a = @[5]
  var x: Pages = @[]
  block:
    let row: Windows = @[toOpenArray(a)]
    x.add row
  assert x[0][0][0] == 5
  assert addr(x[0][0][0]) == addr(a[0])
  x = @[]
  a.add 6
  assert x.len == 0

main()

proc clearRows =
  var a = @[4]
  let empty: Windows = @[]
  var x: Pages = @[empty]
  x[0].add toOpenArray(a)
  assert x[0][0][0] == 4
  x = @[]
  a.add 5
  var rows = [empty]
  for row in rows.mitems: row.add toOpenArray(a)
  assert rows[0][0][1] == 5
  rows[0] = empty
  a.add 6

clearRows()

func firstRow(x: Pages): Windows = x[0]

proc copyRow =
  var a = @[7]
  var saved: Windows = @[]
  block:
    var x: Pages = @[@[toOpenArray(a)]]
    saved = firstRow(x)
    x = @[]
  assert addr(saved[0][0]) == addr(a[0])

copyRow()

proc shareDescriptor =
  var a = @[1]
  var b = @[2]
  let empty: seq[MutOpenArray[int]] = @[]
  var x = @[@[toMutOpenArray(a)], empty]
  block:
    let v = toMutOpenArray(b)
    for row in x.mitems: row.add v
  assert addr(x[0][1][0]) == addr(b[0])
  assert addr(x[1][0][0]) == addr(b[0])
  x = @[]
  b.add 3

shareDescriptor()
