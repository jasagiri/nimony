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

type Pair = object
  left, right: openArray[int]

proc copy(p: var Pair; flag: bool) {.raises.} =
  p.right = p.left
  if flag: raise IOError

proc reset(flag: bool) =
  var a = @[1]
  var p = Pair(left: toOpenArray(a), right: [])
  try:
    copy(p, flag)
    p = Pair(left: [], right: [])
  except:
    p.left = []
    assert p.right[0] == 1
    p.right = []
  a.add 2
  assert a.len == 2

reset(true)
reset(false)

proc beforeCall(flag: bool) =
  var a = @[1]
  var b = @[2]
  var v = toOpenArray(a)
  try:
    v = toOpenArray(b)
    risk(flag)
  except:
    a.add 3
  finally:
    a.add 4
  assert addr(v[0]) == addr(b[0])

beforeCall(true)
beforeCall(false)

proc onSuccess(flag: bool) =
  var a = @[1]
  var b = @[2]
  var v = toOpenArray(a)
  try:
    risk(flag)
    v = toOpenArray(b)
  except:
    b.add 3
  if flag: assert addr(v[0]) == addr(a[0])
  else: assert addr(v[0]) == addr(b[0])

onSuccess(true)
onSuccess(false)
