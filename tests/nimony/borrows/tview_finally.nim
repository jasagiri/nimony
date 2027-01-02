proc fallThrough(flag: bool) =
  var a = @[1]
  var v: openArray[int] = []
  try:
    if flag:
      v = toOpenArray(a)
      return
  finally:
    discard v.len
  a.add 2  # the borrowing path returned

proc release =
  var a = @[1]
  var v = toOpenArray(a)
  block outer:
    try:
      break outer
    finally:
      v = []
  a.add 2
  discard v.len

fallThrough(true)
fallThrough(false)
release()
