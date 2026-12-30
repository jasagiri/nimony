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

func both(a: openArray[int]): Box = Box(left: a, right: a)

proc partial =
  var a = @[1]
  var b = @[2]
  var box = both(a)
  box.left = toOpenArray(b)
  a.add 3  # right can still borrow a
  discard box.right

partial()

proc mix =
  var a = @[1]
  var box = Box(left: [], right: [])
  box = Box(left: box.left.toOpenArray(0, -1), right: toOpenArray(a))
  a.add 2  # reusing left must not hide the new borrow on the right
  discard box.right

mix()
