type Box = object
  left, right: openArray[int]

proc rebind =
  var a = @[1]
  var b = @[2]
  let shared = toOpenArray(a)
  var pair = (Box(left: shared, right: shared), 0)
  pair[0].left = toOpenArray(b)
  a.add 3  # still held by right
  b.add 4  # now held by left
  discard pair[0]

proc escape =
  var box = Box(left: [], right: [])
  block:
    var a = @[1]
    box.right = toOpenArray(a)
  discard box.right

rebind()
escape()
