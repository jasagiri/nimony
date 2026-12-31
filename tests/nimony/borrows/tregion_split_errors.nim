import std/borrowregions

proc writeParent =
  var data = @[1, 2]
  var root = data.borrowMut()
  var parts = root.splitAtMut(1)
  root[0] = 9
  parts.left[0] = 3

proc resize =
  var data = @[1, 2]
  var parts = data.splitAtMut(1)
  data.add 3
  parts.right[0] = 9

proc changeBoth(a, b: var MutRegion[int]) =
  a[0] = 8
  b[0] = 9

proc sameSide =
  var data = @[1, 2]
  var parts = data.splitAtMut(1)
  changeBoth(parts.left, parts.left)

proc overlap =
  var data = @[1, 2, 3]
  var root = data.borrowMut()
  var parts = root.splitAtMut(1)
  var nested = parts.right.reborrow(1, 2)
  parts.right[1] = 7
  nested[0] = 9

writeParent()
resize()
sameSide()
overlap()
