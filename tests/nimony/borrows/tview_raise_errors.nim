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
