import std/assertions

proc risk(flag: bool) {.raises.} =
  if flag: raise IOError

proc recover(flag: bool) =
  var a = @[1]
  var v: openArray[int] = []
  try:
    let local = toOpenArray(a)
    v = local
    risk(flag)
    v = []
  except:
    assert v[0] == 1
    v = []
  a.add 2  # the local died and both paths replaced the outer view
  assert a.len == 2

recover(false)
recover(true)

proc cleanup(flag: bool) =
  var a = @[1]
  var v: openArray[int] = []
  try:
    try:
      v = toOpenArray(a)
      risk(flag)
    finally:
      v = []
  except:
    a.add 2  # the inner finally already ran
  assert v.len == 0

cleanup(true)
cleanup(false)
