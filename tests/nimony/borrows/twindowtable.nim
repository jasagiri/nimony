import std/[assertions, syncio, windowtables]

proc exercise =
  var data = @[10, 20, 30, 40]
  var other = @[1]
  block:
    var t = initWindowTable[string, int](data)
    doAssert t.put("sample", 0, 1)
    doAssert t.put("sample", 1, 4)
    doAssert t.len == 1
    doAssert not t.put("sample", -1, 0)
    doAssert not t.put("sample", 3, 2)
    doAssert not t.put("sample", 1, 5)
    doAssert t.put("empty", 4, 4)
    doAssert t.getWindow("empty").len == 0
    block:
      let v = t.getWindow("sample")
      doAssert v.len == 3
      doAssert v[0] == 20 and v[2] == 40
      other.add 2
    t.del "sample"
    t.del "missing"
    doAssert "sample" notin t
    doAssert t.len == 1
    doAssert t.put("sample", 0, 3)
    var total = 0
    for key, view in t.pairs:
      if key == "sample":
        for x in view: total += x
    echo total
  data.add 50
  echo data.len
  echo other.len

proc indexed =
  # Force growth and deletion on both sides of Table's indexing threshold.
  var data = newSeq[int](50)
  for i in 0 ..< data.len: data[i] = i
  block:
    var t = initWindowTable[int, int](data)
    for i in 0 ..< data.len: doAssert t.put(i, i, i + 1)
    for i in 0 ..< 25: t.del i
    doAssert t.len == 25
    for key, value in t.pairs: doAssert key == value[0]
    for i in 25 ..< 50: doAssert t.getWindow(i)[0] == i
    echo t.len

proc empty =
  var data = newSeq[byte](0)
  var t = initWindowTable[int, byte](data)
  doAssert t.put(0, 0, 0)
  doAssert t.getWindow(0).len == 0
  doAssert not t.put(1, 0, 1)
  doAssert 1 notin t

exercise()
indexed()
empty()
