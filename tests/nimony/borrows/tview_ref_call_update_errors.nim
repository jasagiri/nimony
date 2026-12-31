type
  Pair = ref object
    left, right: openArray[int]
  Reader = ref object
    data: openArray[int]

proc duplicate(v: openArray[int]): Pair =
  Pair(left: v, right: v)

proc incomplete() {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  let pair = duplicate(toOpenArray(a))
  pair.left = toOpenArray(b)
  a.add 5
  discard pair.right.len

proc keep(r: Reader): Reader = r

proc escape(target: Reader) {.used.} =
  var x = @[1, 2]
  var alias = keep(target)
  alias.data = toOpenArray(x)

proc maybeUpdate(flag: bool) {.used.} =
  var y = @[1, 2]
  var z = @[3, 4]
  let r = duplicate(toOpenArray(y))
  r.right = toOpenArray(z)
  if flag: r.left = r.right
  y.add 6
  discard r.left.len
