import std/assertions

type Windows = seq[openArray[int]]

proc main =
  var a = @[1]
  var x: Windows = @[]
  x.add toOpenArray(a)
  assert x.len == 1
  assert x[0][0] == 1
  x = @[]
  a.add 2
  assert a.len == 2

main()

proc copyOne(x: var seq[int]; v: sink openArray[int]) =
  x.add v[0]

proc numbers =
  var a = @[3]
  var x: seq[int] = @[]
  copyOne(x, toOpenArray(a))
  a.add 4
  assert x[0] == 3

numbers()
