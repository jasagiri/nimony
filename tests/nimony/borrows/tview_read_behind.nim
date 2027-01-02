import std/assertions

# A value that is read behind a view is read when the call or the constructor
# is complete. A later argument may write what the view does not refer to.

type Reader = object
  data: openArray[int]

func wrap(s: seq[int]): Reader = Reader(data: toOpenArray(s))
proc show(a, b: int): int = a + b

proc grow(s: var seq[int]): int =
  s.add 1
  result = s.len

proc others =
  var s = @[1, 2]
  var t = @[3]
  let p = (wrap(s).data[0], grow(t))
  assert p[0] == 1 and p[1] == 2
  assert show(wrap(s).data[1], grow(t)) == 5
  let picked = ((wrap(t), wrap(s))[0].data[0], grow(s))
  assert picked[0] == 3 and picked[1] == 3

others()

proc before =
  var s = @[1, 2]
  let p = (grow(s), wrap(s).data[0])
  assert p[0] == 3 and p[1] == 1

before()

proc incoming(v: openArray[int]; t: var seq[int]) =
  let p = (v[0], grow(t))
  assert p[0] == 1

proc parameter =
  let s = @[1]
  var t = @[2]
  incoming s, t

parameter()
