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

proc update(x: Windows; a: var seq[int]) =
  a.add x[0][0]

proc different =
  var a = @[5]
  var b = @[6]
  update(pack(a), b)
  assert b[1] == 5
  a.add 7

different()
