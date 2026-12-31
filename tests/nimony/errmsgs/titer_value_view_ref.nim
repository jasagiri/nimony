# The iterator frame keeps the holder alive, but not the data its view refers to.
type Reader = ref object
  data: openArray[int]

proc make(): iterator (x: Reader): int {.closure.} =
  result = iterator (x: Reader): int {.closure.} =
    yield x.data.len

discard make()
