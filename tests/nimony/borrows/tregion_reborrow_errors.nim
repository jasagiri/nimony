import std/borrowregions

proc writeParent =
  var data = @[1, 2]
  var parent = data.borrowMut()
  var child = parent.reborrow(0, 1)
  parent[0] = 9
  child[0] = 7

proc borrowAgain =
  var data = @[1, 2]
  var parent = data.borrowMut()
  var first = parent.reborrow(0, 1)
  var second = parent.reborrow(0, 1)
  first[0] = 7
  second[0] = 8

proc resize =
  var data = @[1, 2]
  var parent = data.borrowMut()
  var child = parent.reborrow(0, 1)
  data.add 3
  child[0] = 7

writeParent()
borrowAgain()
resize()
