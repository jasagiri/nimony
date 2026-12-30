type Reader = object
  data: openArray[int]

func wrap(a: openArray[int]): Reader = Reader(data: a)
func pass(a: openArray[int]): openArray[int] = a
proc read(r: Reader; dst: var seq[int]) = discard
proc take(r: sink Reader; dst: var seq[int]) = discard
proc use(v: openArray[int]; dst: var seq[int]) = discard

proc main =
  var a = @[1]
  var b = @[2]
  read(Reader(data: toOpenArray(a)), a)
  read(wrap(a), a)
  read((wrap(b), wrap(a))[1], a)
  take(Reader(data: toOpenArray(a)), a)
  use(pass(a), a)
  use(wrap(a).data, a)

main()

proc push(a: var seq[int]): int =
  a.add 3
  result = a.len
proc after(r: Reader; n: int) = discard
proc view(x: openArray[int]; n: int) = discard

proc ordered =
  var a = @[1]
  var b = @[2]
  after(wrap(a), push(a))
  after((wrap(a), wrap(b))[0], push(a))
  view(wrap(a).data, push(a))
  view(pass(a), push(a))

ordered()
