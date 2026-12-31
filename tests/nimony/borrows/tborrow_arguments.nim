import std/assertions

proc update(x: var string; y: string) = x = y
proc both(x, y: var string) =
  x = "x"
  y = "y"

proc direct() =
  var a = @["a", "b"]
  var b = @["c"]
  both(a[0], a[1])
  doAssert a[0] == "x" and a[1] == "y"
  update(a[0], b[0])
  doAssert a[0] == "c"
  var source = "text"
  var target = ""
  for ch in source: target.add ch
  source.add '!'
  doAssert target == "text" and source.len == 5

direct()
