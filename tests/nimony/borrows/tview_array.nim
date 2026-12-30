import std/assertions

proc main =
  var a = @[1]
  var b = @[2]
  var h: array[4..5, openArray[int]] = [toOpenArray(a), toOpenArray(b)]
  let live = h[5]
  h[4] = toOpenArray(b)
  a.add 3
  assert live[0] == h[4][0]
main()

type Views = array[4..5, openArray[int]]
func pair(a: openArray[int]): Views = [a, a]

proc replaceAll =
  var a = @[1]
  var b = @[2]
  var v = pair(a)
  v[4] = toOpenArray(b)
  assert v[5][0] == 1
  v[5] = toOpenArray(b)
  a.add 3
  assert v[4][0] == 2

replaceAll()
