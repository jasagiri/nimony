import std/assertions

# A constructor only copies a view. Who uses the element reads through it, and
# the storage must not have changed until then.

type
  Reader = object
    data: openArray[int]
  Two = object
    r: Reader
    n: int

func wrap(v: openArray[int]): Reader = Reader(data: v)
proc clear(a: var seq[int]): int =
  result = a.len
  a = @[]
proc drop(a: var seq[openArray[int]]): int =
  result = a.len
  a = @[]
proc use(r: Reader) = assert r.data[0] == 1
proc read(r: Reader; n: int) = assert r.data[0] == n

proc elementUsed =
  var a = @[1]
  var b = @[2]
  read((wrap(a), wrap(b))[1], clear(b))

elementUsed()

proc tupleStored =
  var s = @[1]
  let p = (wrap(s), clear(s))
  use p[0]

tupleStored()

proc nested =
  var s = @[1]
  let p = ((wrap(s), 1), clear(s))
  use p[0][0]

nested()

proc objectStored =
  var s = @[1]
  let p = Two(r: wrap(s), n: clear(s))
  use p.r

objectStored()

# The view itself is read from `views` after `drop`.
proc placeOfTheView =
  var s = @[1]
  var views: seq[openArray[int]] = @[toOpenArray(s)]
  let q = (views[0], drop(views))
  assert q[0][0] == 1

placeOfTheView()
