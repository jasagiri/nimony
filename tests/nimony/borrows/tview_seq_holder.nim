import std/assertions

type Bag = object
  views: seq[openArray[int]]

proc replace =
  var a = @[1]
  var b = @[2]
  var x = Bag(views: @[toOpenArray(a)])
  assert x.views[0][0] == 1
  x = Bag(views: @[toOpenArray(b)])
  a.add 3
  assert x.views[0][0] == 2

replace()
