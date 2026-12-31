import std/borrowsources

proc second*[T](a, b: var T): var T {.borrowFrom(b).} =
  result = b

proc choose*[T](left, right: openArray[T]; takeRight: bool): openArray[T] {.borrowFrom((left, right)).} =
  if takeRight: return right
  result = left

proc first*(a, b: var int): var int {.borrowFrom(a).} =
  result = a
