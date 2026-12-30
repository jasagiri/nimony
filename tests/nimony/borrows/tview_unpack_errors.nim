type Box = object
  data: openArray[int]

proc unpack =
  var a = @[1]
  var b = @[2]
  var v = toOpenArray(a)
  var count = 0
  (v, count) = (toOpenArray(b), 1)
  b.add 3
  discard v[count - 1]

proc outer =
  var box = Box(data: [])
  var count = 0
  block:
    var a = @[1]
    let pair = (toOpenArray(a), 1)
    (box.data, count) = pair
  discard box.data[count - 1]

unpack()
outer()

# Assigning several destinations at once still writes the borrowed one.
proc overwrite =
  var a = @[1]
  let v = toOpenArray(a)
  var count = 0
  (a, count) = (@[2], 1)
  discard v[count - 1]

overwrite()
