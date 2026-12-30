type Small = object
  view: openArray[int]
  data: array[1, int]

func field(x: Small): openArray[int] = toOpenArray(x.data)

# The descriptor came from the caller. Its container is a temporary.
func local(x: openArray[int]): openArray[int] = field(Small(view: x, data: [1]))
func outer(x: openArray[int]): openArray[openArray[int]] = toOpenArray([x])
