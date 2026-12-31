import std/windowtables

proc resizeAfterPut =
  var data = @[10, 20]
  var t = initWindowTable[int, int](data)
  discard t.put(1, 0, 2)
  data.add 30
  discard t.len

proc resizeAfterDel =
  var data = @[10, 20]
  var t = initWindowTable[int, int](data)
  discard t.put(1, 0, 2)
  t.del 1
  data.add 30
  discard t.put(2, 0, 1)

proc replaceActive =
  var data = @[10, 20]
  var t = initWindowTable[int, int](data)
  discard t.put(1, 0, 2)
  let v = t.getWindow(1)
  discard t.put(1, 0, 1)
  discard v.len

proc removeActive =
  var data = @[10, 20]
  var t = initWindowTable[int, int](data)
  discard t.put(1, 0, 2)
  let v = t.getWindow(1)
  t.del 1
  discard v.len

proc removeDuringIteration =
  var data = @[10, 20]
  var t = initWindowTable[int, int](data)
  discard t.put(1, 0, 2)
  for k, v in t.pairs:
    t.del 1
    discard v.len

proc insertDuringIteration =
  var data = @[10, 20]
  var t = initWindowTable[int, int](data)
  discard t.put(1, 0, 2)
  for k, v in t.pairs:
    discard t.put(2, 0, 1)
    discard v.len

resizeAfterPut()
resizeAfterDel()
replaceActive()
removeActive()
removeDuringIteration()
insertDuringIteration()
