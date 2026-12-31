proc second*[T](tag: int; a, b: var T): var T from b {.noinline.} =
  if tag == 0: return b
  result = b

proc window*[T](a, b, c: openArray[T]; chooseB: bool): openArray[T] from (b, c) =
  if chooseB: return b
  result = c

proc last*[T](a, b: openArray[T]): openArray[T] from b =
  result = b
