type Storage = object
  data: array[2, int]

func fromField(s: Storage): openArray[int] = toOpenArray(s.data)

func values(n: int): openArray[int] = toOpenArray([n, n + 1])
func constants(): openArray[int] = toOpenArray([1, 2])
func indirect(n: int): openArray[int] = fromField(Storage(data: [n, 2]))
func small(): openArray[char] = toOpenArray("abc")

proc outer =
  var v: openArray[int] = []
  block:
    v = toOpenArray([1, 2])
  discard v.len

discard values(1)
discard constants()
discard indirect(1)
discard small()
outer()
