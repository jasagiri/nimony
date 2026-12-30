import std/assertions

type Windows = seq[openArray[int]]

func pack(a: openArray[int]): Windows = @[a]
proc clear(a: var seq[int]): int =
  result = a.len
  a = @[]

proc read(x: Windows; n: int) = assert x[0][0] == n

proc main =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  read(pack(a), clear(b))
  read((pack(a), pack(c))[0], clear(c))
  assert b.len == 0
  assert c.len == 0

main()
