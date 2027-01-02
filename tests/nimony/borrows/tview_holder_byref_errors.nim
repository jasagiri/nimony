type Small = object
  view: openArray[int]
  data: array[1, int]

func field(x: Small): openArray[int] = toOpenArray(x.data)

# The descriptor came from the caller. Its container is a temporary.
func local(x: openArray[int]): openArray[int] = field(Small(view: x, data: [1]))
func outer(x: openArray[int]): openArray[openArray[int]] = toOpenArray([x])

func wrap(x: openArray[int]): Small = Small(view: x, data: [2])
func nested(x: openArray[int]): openArray[int] = field(wrap(x))
func direct(x: openArray[int]): openArray[int] = toOpenArray(wrap(x).data)

proc blockExit(x: openArray[int]) =
  var v: openArray[int] = []
  block:
    v = field(wrap(x))
  discard v.len
