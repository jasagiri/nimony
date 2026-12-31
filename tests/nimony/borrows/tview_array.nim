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

proc dynamic(i: range[-2 .. -1]) =
  var a = @[1]
  var b = @[2]
  var v: array[-2 .. -1, openArray[int]] = [[], []]
  v[i] = toOpenArray(a)
  v[-2] = toOpenArray(b)
  if i == -1: assert v[-1][0] == 1
  v[-1] = toOpenArray(b)
  a.add 3
  assert v[-2][0] == 2

dynamic(-2)
dynamic(-1)

proc singleton(i: range[4..4]) =
  var a = @[1]
  var b = @[2]
  var v: array[4..4, openArray[int]] = [toOpenArray(a)]
  v[i] = toOpenArray(b)
  a.add 3
  assert v[4][0] == 2

singleton(4)
