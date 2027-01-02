import std/borrowregions

proc copyGroup() =
  var data = @[1'i32, 2'i32, 3'i32]
  var original = data.tryBorrowDisjoint([(0, 1), (1, 3)])
  var copy = original
  copy.parts[0][0] = 8
  original.parts[0][0] = 9

copyGroup()
