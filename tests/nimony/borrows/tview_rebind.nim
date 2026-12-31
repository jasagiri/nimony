import std/assertions

type Box = object
  data: openArray[int]

proc main(cond: bool) =
  var a = @[1]
  var b = @[2]
  var pair = (Box(data: toOpenArray(a)), 0)
  if cond:
    pair[0].data = toOpenArray(b)
  else:
    pair[0] = Box(data: toOpenArray(b))
  a.add 3  # neither branch still borrows a
  assert pair[0].data[0] == 2

main(true)
main(false)
