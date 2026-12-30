proc earlyReturn(a: var seq[int]; flag: bool): openArray[int] =
  try:
    if flag: return toOpenArray(a)
    return []
  finally:
    a.add 2  # the first return still borrows a

proc leave =
  var a = @[1]
  var v: openArray[int] = []
  block outer:
    try:
      break outer
    finally:
      v = toOpenArray(a)
  a.add 2
  discard v.len

var data = @[1]
discard earlyReturn(data, true)
leave()
