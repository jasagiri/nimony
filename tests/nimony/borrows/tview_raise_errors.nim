proc risk(flag: bool) {.raises.} =
  if flag: raise IOError

proc viaCall(flag: bool) =
  var a = @[1]
  var v: openArray[int] = []
  try:
    v = toOpenArray(a)
    risk(flag)
    v = []
  except:
    a.add 2
  discard v.len

proc direct(flag: bool) {.raises.} =
  var a = @[1]
  var v: openArray[int] = []
  try:
    v = toOpenArray(a)
    if flag: raise IOError
    v = []
  except: discard
  a.add 2
  discard v.len

proc escape(flag: bool) =
  var v: openArray[int] = []
  try:
    var a = @[1]
    v = toOpenArray(a)
    risk(flag)
    v = []
  except: discard
  discard v.len

viaCall(true)
try: direct(true)
except: discard
escape(true)

proc nested(flag: bool) =
  var a = @[1]
  var v: openArray[int] = []
  try:
    try:
      risk(flag)
    finally:
      v = toOpenArray(a)
    v = []
  except:
    a.add 2  # only the exceptional path still borrows a
  discard v.len

nested(true)

type Pair = object
  left, right: openArray[int]

proc copy(p: var Pair; flag: bool) {.raises.} =
  p.right = p.left
  if flag: raise IOError

proc copiedBeforeRaise(flag: bool) =
  var a = @[1]
  var b = @[2]
  var p = (Pair(left: toOpenArray(a), right: []),
           Pair(left: toOpenArray(b), right: []))
  try:
    copy(p[0], flag)
    p[0] = Pair(left: [], right: [])
  except:
    p[0].left = []
    p[1].left = []
    b.add 3  # the callee could only change p[0]
    a.add 3  # p[0].right may still borrow a
    discard p[0].right.len

copiedBeforeRaise(true)

proc afterCall(flag: bool) =
  var a = @[1]
  var b = @[2]
  var v = toOpenArray(a)
  try:
    risk(flag)
    v = toOpenArray(b)
  except:
    a.add 2
  discard v.len

afterCall(true)

proc twoCalls(flag: bool) =
  var a = @[1]
  var b = @[2]
  var v = toOpenArray(a)
  try:
    risk(flag)
    v = toOpenArray(b)
    risk(not flag)
    v = []
  except:
    a.add 3
    b.add 4
  discard v.len

twoCalls(true)
