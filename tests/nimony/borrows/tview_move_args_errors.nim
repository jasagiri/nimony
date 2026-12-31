type Reader = object
  data: openArray[int]

func wrap(v: openArray[int]): Reader = Reader(data: v)
proc drop(a: sink seq[int]): int = a.len
proc take(v: openArray[int]; a: sink seq[int]) = discard
proc reverse(a: sink seq[int]; v: openArray[int]) = discard
proc read(r: Reader; count: int) = discard

proc main =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  var d = @[4]
  take(a, a)
  reverse(b, b)
  read(wrap(c), drop(c))
  let pair = (wrap(d), drop(d))
  discard pair[0].data.len

main()
