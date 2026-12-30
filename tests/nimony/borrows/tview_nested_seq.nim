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
