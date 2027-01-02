type Reader = object
  data: openArray[int]

func get(r: Reader): openArray[int] = r.data
func first(t: (openArray[int], int)): openArray[int] = t[0]

proc unwrap =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  let x = get(Reader(data: toOpenArray(a)))
  let y = first((toOpenArray(b), 0))
  let z = toOpenArray([toOpenArray(c)])[0]
  a.add 4
  b.add 5
  c.add 6
  discard x.len + y.len + z.len

proc local(): openArray[int] =
  var a = @[1]
  result = get(Reader(data: toOpenArray(a)))

unwrap()
discard local()
