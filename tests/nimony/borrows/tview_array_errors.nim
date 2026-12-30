# A dynamic index may select either element. A dynamic write does not
# definitely release any particular element's previous borrow.
proc pick(i: range[0..1]) =
  var a = @[1]
  var b = @[2]
  var views = [toOpenArray(a), toOpenArray(b)]
  let v = views[i]
  views = [toOpenArray([1]), toOpenArray([2])]
  a.add 3
  b.add 4
  discard v.len

proc put(i: range[0..1]) =
  var a = @[1]
  var b = @[2]
  var views = [toOpenArray(a), toOpenArray(a)]
  views[i] = toOpenArray(b)
  let v = views[0]
  views = [toOpenArray([1]), toOpenArray([2])]
  a.add 3
  b.add 4
  discard v.len

pick(1)
put(0)

func pair(a: openArray[int]): array[2, openArray[int]] = [a, a]
func many(a: openArray[int]): array[100, openArray[int]] =
  var v {.noinit.}: array[100, openArray[int]]
  for i in 0 ..< 100: v[i] = a
  result = v

proc partial =
  var a = @[1]
  var b = @[2]
  var small = pair(a)
  var large = many(b)
  let empty: openArray[int] = []
  small[0] = empty
  large[0] = empty
  a.add 3
  b.add 4
  discard small[1].len + large[99].len

partial()

type Inner = object
  data: openArray[int]

func nested(a: openArray[int]): array[2, Inner] = [Inner(data: a), Inner(data: a)]

proc leaveOne =
  var a = @[1]
  var v = nested(a)
  v[0].data = []
  a.add 2
  discard v[1].data.len

leaveOne()

proc dynamic(i, j: int) =
  var a = @[1]
  var v: array[2, openArray[int]] = [[], []]
  let empty: openArray[int] = []
  v[i] = toOpenArray(a)
  v[j] = empty  # not necessarily the same index
  v[0] = empty
  a.add 2
  v[1] = empty
  a.add 3

dynamic(1, 0)

proc singleton(i: int) =
  var a = @[1]
  var b = @[2]
  var v = [toOpenArray(a)]
  v[i] = toOpenArray(b)
  a.add 3
  b.add 4
  discard v[0].len

singleton(0)
