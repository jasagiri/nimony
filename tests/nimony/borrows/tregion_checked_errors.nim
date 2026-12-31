import std/borrowregions

proc resize(k: int) =
  var data = @[1, 2, 3, 4]
  var pieces = data.tryBorrowDisjoint([(0, k), (k, 4)])
  data.add 5
  pieces.parts[0][0] = 9

proc writeParent() =
  var data = @[1, 2, 3]
  var parent = data.borrowMut()
  var pieces = parent.tryBorrowDisjoint([(0, 1), (1, 3)])
  parent[0] = 9
  pieces.parts[0][0] = 7

proc change(a, b: var MutRegion[int]) =
  a[0] = 7
  b[0] = 8

proc samePart() =
  var data = @[1, 2, 3]
  var pieces = data.tryBorrowDisjoint([(0, 1), (1, 3)])
  change(pieces.parts[0], pieces.parts[0])

proc escape(): DisjointRegions[2, int] =
  var data = @[1, 2, 3]
  result = data.tryBorrowDisjoint([(0, 1), (1, 3)])

resize(2)
writeParent()
samePart()
discard escape()

proc mutateSource() =
  var s = @[1, 2, 3]
  var pieces = s.tryBorrowDisjoint([(0, 1), (1, 3)])
  s[1] = 9
  pieces.parts[1][0] = 7

proc mutateArray() =
  var a = [1, 2, 3]
  var pieces = a.tryBorrowDisjoint([(0, 1), (1, 3)])
  a[1] = 9
  pieces.parts[1][0] = 7

proc borrowTwice() =
  var s = @[1, 2, 3]
  var a = s.tryBorrowDisjoint([(0, 1), (1, 3)])
  var b = s.tryBorrowDisjoint([(0, 1), (1, 3)])
  change(a.parts[1], b.parts[1])

mutateSource()
mutateArray()
borrowTwice()
