proc wrong(a, b, c: openArray[int]): openArray[int] from (b, c) =
  result = a

proc select(a, b: openArray[int]): openArray[int] from b = result = b
proc erasesSource(a, b: openArray[int]): openArray[int] =
  return select(a, b)
