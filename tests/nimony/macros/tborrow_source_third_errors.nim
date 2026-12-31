import std/borrowsources

proc outside(a, b, third: openArray[int]): openArray[int] {.borrowFrom((a, b)).} =
  result = third
