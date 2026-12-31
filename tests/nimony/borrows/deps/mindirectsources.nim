type
  Accessor*[T] = proc(tag: int; left, right: var T): var T from right
  Selector*[T] = proc(ignore, left, right: openArray[T]; first: bool): openArray[T] from (right, left)

proc forward*[T](f: Accessor[T]; a, b: var T): var T from b =
  result = f(0, a, b)

proc choose*[T](f: Selector[T]; a, b, c: openArray[T]; useB: bool): openArray[T] from (b, c) =
  result = f(a, b, c, useB)
