import std/assertions

type Reader = object
  data: openArray[int]

func wrap(a: openArray[int]): Reader = Reader(data: a)
proc append(r: Reader; dst: var seq[int]) = dst.add r.data[0]

proc main =
  var a = @[1]
  var b = @[2]
  append(Reader(data: toOpenArray(b)), a)
  append((wrap(a), wrap(b))[1], a)
  assert a.len == 3
  assert a[1] == 2
  assert a[2] == 2

main()

proc push(a: var seq[int]): int =
  a.add 3
  result = a.len

proc before(n: int; r: Reader) = assert n == r.data.len
proc after(r: Reader; n: int) = assert n == r.data.len + 1

proc ordered =
  var a = @[1]
  var b = @[2, 4]
  before(push(a), wrap(a))
  after((wrap(b), wrap(a))[0], push(a))

ordered()

proc tupleOrder =
  var a = @[1]
  var b = @[2]
  let pair = (push(a), wrap(a))
  assert pair[0] == pair[1].data.len
  let other = (wrap(a), push(b))
  assert other[0].data[0] == 1

tupleOrder()
