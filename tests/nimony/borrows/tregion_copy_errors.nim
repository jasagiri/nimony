import std/borrowregions

proc copyRegion =
  var data = @[10'i32, 20'i32]
  var parent = data.borrowMut()
  var copy = parent
  copy[0] = 9
  parent[0] = 8

copyRegion()
