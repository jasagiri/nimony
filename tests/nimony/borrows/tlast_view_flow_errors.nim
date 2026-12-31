{.feature: "lastViewRead".}
import std/[borrowregions, syncio]

proc risk(flag: bool) {.raises.} =
  if flag: raise IOError

proc copyNeeded() =
  var a = @[1]
  let v = a.toOpenArray()
  let copy = v
  let copy2 = copy
  echo v.len
  a.add 2
  echo copy2[0]

proc loopAgain() =
  var a = @[1, 2]
  let v = a.toOpenArray()
  var i = 0
  while i < 2:
    echo v[i]
    inc i
    if i == 1:
      a.add 3
      continue

proc afterBreak(flag: bool) =
  var a = @[1]
  let v = a.toOpenArray()
  block done:
    if flag:
      echo v.len
      a.add 2
      break done
  echo v[0]

proc handler(flag: bool) =
  var a = @[1, 2]
  let v = a.toOpenArray()
  try:
    echo v[0]
    a.add 3
    risk(flag)
  except:
    echo v[1]

proc leaveThroughCleanup(flag: bool) =
  var a = @[1]
  let v = a.toOpenArray()
  try:
    if flag:
      a.add 2
      return
  finally:
    echo v[0]

proc pendingChild() =
  var a = @[1, 2]
  var root = a.borrowMut()
  var child = root.reborrow(0, 2)
  var nested = child.reborrow(0, 1)
  a.add 3
  root[0] = 4
  child[0] = 5
  nested[0] = 6

proc retainedCopy() =
  var a = @[1]
  let v = a.toOpenArray()
  let copy = v
  proc read() {.closure.} = echo copy[0]
  a.add 2
  read()

copyNeeded()
loopAgain()
afterBreak(true)
handler(true)
leaveThroughCleanup(true)
pendingChild()
retainedCopy()

proc splitInUse() =
  var data = @[1, 2, 3, 4]
  var pair = data.splitAtMut(2)
  var child = pair.left.reborrow(0, 1)
  pair.right[0] = 26
  pair.left[1] = 27
  data.add 28
  child[0] = 29

proc customConsumer() =
  var data = @[1]
  let view = data.toOpenArray()
  proc consume(x: openArray[int]) = discard
  consume(view)
  data.add 2

splitInUse()
customConsumer()
