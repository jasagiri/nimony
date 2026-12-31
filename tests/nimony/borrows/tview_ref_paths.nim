import std/syncio

type
  Reader = ref object
    data: openArray[int]
  Pair = object
    left, right: Reader
  Box = ref object
    pair: Pair
  Outer = object
    box: Box

proc nested() =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  var d = @[4]
  let first = Reader(data: toOpenArray(a))
  let second = Reader(data: toOpenArray(b))
  let outer = Outer(box: Box(pair: Pair(left: first, right: second)))
  let alias = outer.box.pair.left
  let copy = alias
  let group = [outer.box.pair.left, second]
  outer.box.pair.left.data = toOpenArray(c)
  a.add 5
  echo first.data[0], " ", copy.data[0], " ", group[0].data[0], " ", group[1].data[0]
  group[1].data = toOpenArray(d)
  b.add 6
  echo outer.box.pair.right.data[0], " ", a.len, " ", b.len

proc redirect() =
  var a = @[7]
  var b = @[8]
  var c = @[9]
  let first = Reader(data: toOpenArray(a))
  let other = Reader(data: toOpenArray(b))
  let box = Box(pair: Pair(left: first, right: other))
  let alias = box
  alias.pair.right = first
  let selected = box.pair.right
  selected.data = toOpenArray(c)
  a.add 10
  echo first.data[0], " ", alias.pair.right.data[0], " ", other.data[0]

proc branches(flag: bool) =
  var a = @[11]
  var b = @[22]
  var c = @[33]
  var d = @[44]
  let first = Reader(data: toOpenArray(a))
  let second = Reader(data: toOpenArray(b))
  let pair = Pair(left: first, right: second)
  block:
    let selected = if flag: pair.left else: pair.right
    selected.data = toOpenArray(c)
    echo pair.left.data[0], " ", pair.right.data[0]
  # Both possible targets have been overwritten.
  first.data = toOpenArray(d)
  second.data = toOpenArray(d)
  a.add 1
  b.add 1
  c.add 1
  echo pair.left.data[0], " ", pair.right.data[0]

proc sameTarget(flag: bool) =
  var a = @[1]
  var b = @[2]
  let first = Reader(data: toOpenArray(a))
  var pair = Pair(left: first, right: Reader(data: []))
  pair.right = first
  let selected = if flag: pair.left else: pair.right
  selected.data = toOpenArray(b)
  a.add 3
  echo first.data[0], " ", pair.left.data[0], " ", pair.right.data[0]

proc sibling(arg: Reader) =
  var local = @[5]
  let outer = Box(pair: Pair(left: arg, right: Reader(data: [])))
  outer.pair.right.data = toOpenArray(local)
  echo outer.pair.right.data[0]

nested()
redirect()
branches(true)
branches(false)
sameTarget(true)
sameTarget(false)
sibling(Reader(data: []))
