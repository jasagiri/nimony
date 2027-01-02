import std/tables

proc liveEntry() =
  var a = @[1]
  var b = @[2]
  var t = initTable[int, openArray[int]]()
  t[1] = a.toOpenArray()
  t[2] = b.toOpenArray()
  t.del(1)
  b.add 3
  discard t.getOrQuit(2)[0]

proc dynamicKey(key: int) =
  var a = @[1]
  var t = initTable[int, openArray[int]]()
  t[key] = a.toOpenArray()
  t.del(2)
  a.add 2

proc duplicate() =
  var a = @[1]
  var t = initTable[string, openArray[int]]()
  t["first"] = a.toOpenArray()
  t["second"] = a.toOpenArray()
  t.del("first")
  a.add 1

proc branch(flag: bool) =
  var a = @[1]
  var t = initTable[int, openArray[int]]()
  t[0] = a.toOpenArray()
  if flag: t.del(0)
  a.add 1

proc escape() =
  var t = initTable[int, openArray[int]]()
  block:
    var a = @[1]
    t[0] = a.toOpenArray()
  discard t.len

proc storeOutside(t: var Table[int, openArray[int]]) =
  var a = @[1]
  t[0] = a.toOpenArray()

liveEntry()
dynamicKey(1)
duplicate()
branch(false)
escape()
var t = initTable[int, openArray[int]]()
storeOutside(t)

proc copiedTable() =
  var a = @[1]
  var t = initTable[int, openArray[int]]()
  t[0] = a.toOpenArray()
  let other = t
  t.clear()
  a.add 3
  discard other.len

proc copiedView() =
  var a = @[1]
  var t = initTable[int, openArray[int]]()
  t[0] = a.toOpenArray()
  let v = t.getOrQuit(0)
  t.del(0)
  a.add 3
  discard v[0]

copiedTable()
copiedView()
