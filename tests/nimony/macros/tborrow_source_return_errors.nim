import std/borrowsources

proc wrong(a, b: var int): var int {.borrowFrom(b).} =
  result = a
