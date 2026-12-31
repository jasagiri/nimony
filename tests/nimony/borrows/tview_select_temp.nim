import std/assertions

type
  Reader = ref object
    data: openArray[int]
  View = object
    data: openArray[int]

proc size(x: openArray[int]): int = x.len
proc size(r: Reader): int = r.data.len
proc whole(v: View): openArray[int] = v.data
proc both(x, y: openArray[int]): int = x.len * 10 + y.len

# The value of an `if` or `case` expression goes into a hidden variable. Its
# borrow ends with the statement.
proc main(c: bool) =
  var a = @[1]
  var b = @[2, 3]
  let n = size(if c: toOpenArray(a) else: toOpenArray(b))
  a.add 4
  b.add 5
  let m = (if c: toOpenArray(a) else: toOpenArray(b)).len
  a.add 6
  b.add 7
  let k = size(if c: Reader(data: toOpenArray(a)) else: Reader(data: toOpenArray(b)))
  a.add 8
  b.add 9
  assert n * 100 + m * 10 + k == (if c: 123 else: 234)
  for i in 0 ..< 2:
    let s = both(whole(if c: View(data: toOpenArray(a)) else: View(data: toOpenArray(b))),
      case i
      of 0: toOpenArray(b)
      else: toOpenArray(a))
    assert s == (if c: a.len else: b.len) * 10 + (if i == 0: b.len else: a.len)
    a.add i
    b.add i

main(true)
main(false)
