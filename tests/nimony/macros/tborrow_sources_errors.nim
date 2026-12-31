import std/borrowsources

proc unknown(a, b: var int): var int {.borrowFrom(c).} =
  result = b

proc invalidPair(a, b: openArray[int]): openArray[int] {.borrowFrom((a, c)).} =
  result = b

proc mismatch(a: var int; b: var bool): var int {.borrowFrom(b).} =
  result = b
