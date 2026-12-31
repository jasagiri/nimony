type Windows = seq[openArray[int]]

func pack(a: openArray[int]): Windows = @[a]
proc clear(a: var seq[int]): int =
  result = a.len
  a = @[]

proc read(x: Windows; n: int) = discard
proc drop(a: sink seq[int]): int = a.len
proc take(x: Windows; a: sink seq[int]) = discard
proc reverse(a: sink seq[int]; x: Windows) = discard

proc main =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  var d = @[4]
  read(pack(a), clear(a))
  read(@[toOpenArray(b)], drop(b))
  take(pack(c), c)
  reverse(d, pack(d))

main()

proc update(x: Windows; a: var seq[int]) = discard
proc change(a: var seq[int]; x: sink Windows) = discard

proc same =
  var a = @[1]
  var b = @[2]
  update(pack(a), a)
  change(b, @[toOpenArray(b)])

same()
