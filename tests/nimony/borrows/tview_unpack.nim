import std/assertions

proc main =
  var a = @[1]
  var b = @[2]
  var v = toOpenArray(a)
  var w = toOpenArray(b)
  (v, w) = (w, v)
  assert v[0] == 2
  assert w[0] == 1
  w = toOpenArray(b)
  a.add 3
  assert w[0] == 2

main()
