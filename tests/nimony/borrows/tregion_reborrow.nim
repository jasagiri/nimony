import std/[assertions, borrowregions, syncio]

proc check =
  var data = @[1, 2, 3, 4]
  block:
    var root = data.borrowMut()
    block:
      var child = root.reborrow(1, 4)
      doAssert child.len == 3
      block:
        var nested = child.reborrow(1, 2)
        nested[0] = 30
      child[0] = 20
    block:
      var child = root.reborrow(2, 4)
      doAssert child[0] == 30
      child[1] = 40
    root[0] = 10
    block:
      let empty = root.reborrow(4, 4)
      doAssert empty.len == 0
  data.add 50
  for x in data: echo x

  var shifted: array[4..6, int] = [1, 2, 3]
  block:
    var root = shifted.borrowMut()
    var child = root.reborrow(0, 1)
    child[0] = 11
  doAssert shifted[4] == 11

check()
