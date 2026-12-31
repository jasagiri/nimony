# Moving the seq into the iterator frame cannot extend the lifetime of
# the data referenced by its elements.
type Windows = seq[openArray[int]]

proc make(): iterator (x: sink Windows): int {.closure.} =
  result = iterator (x: sink Windows): int {.closure.} =
    yield x[0].len

discard make()
