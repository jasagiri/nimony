{.feature: "lastViewRead".}
{.feature: "borrowedFields".}
import std/tables
import deps/mresultsources

type Reader = object
  item: lent int

proc stored(flag: bool) =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  var t = initTable[int, openArray[int]]()
  t[0] = window(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), flag)
  t[1] = b.toOpenArray()
  t.del(1)
  a.add 4
  b.add 5
  c.add 6
  discard t.getOrQuit(0)[0]

proc held() =
  var a = @[2]
  let reader = Reader(item: a[0])
  let view = a.toOpenArray()
  let n = view[0]
  a.add n
  discard reader.item

stored(false)
held()
