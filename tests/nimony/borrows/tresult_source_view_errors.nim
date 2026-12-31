import deps/mresultsources

proc wrong(a, b, c: openArray[int]): openArray[int] from (b, c) =
  result = a

proc select(a, b: openArray[int]): openArray[int] from b = result = b
proc erasesSource(a, b: openArray[int]): openArray[int] =
  return select(a, b)

proc dropsOne(a, b, c: openArray[int]; chooseB: bool): openArray[int] from b =
  result = window(a, b, c, chooseB)
