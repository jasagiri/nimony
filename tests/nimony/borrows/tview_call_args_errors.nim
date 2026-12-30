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
