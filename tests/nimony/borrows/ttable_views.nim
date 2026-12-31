import std/[tables, assertions]

proc ints() =
  var a = @[1, 2]
  var b = @[3]
  var t = initTable[int, openArray[int]]()
  t[1] = a.toOpenArray()
  t[2] = b.toOpenArray()
  t.del(1)
  a.add 4
  doAssert t.getOrQuit(2)[0] == 3
  t[2] = a.toOpenArray()
  b.add 5
  doAssert t.getOrQuit(2)[2] == 4
  t.clear()
  a.add 6
  doAssert t.len == 0

proc strings() =
  var a = @[1, 2]
  var b = @[3]
  var t = initTable[string, openArray[int]]()
  t["alpha"] = a.toOpenArray()
  t["beta"] = b.toOpenArray()
  t.del("alpha")
  a.add 4
  doAssert t.getOrQuit("beta")[0] == 3
  t.del("beta")
  b.add 5

ints()
strings()
