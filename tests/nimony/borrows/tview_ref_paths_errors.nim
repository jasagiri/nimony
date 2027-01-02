type
  Reader = ref object
    data: openArray[int]
  Pair = object
    left, right: Reader
  Box = ref object
    pair: Pair

proc external(arg: Reader) {.used.} =
  var a = @[1]
  let pair = Pair(left: arg, right: Reader(data: []))
  pair.left.data = toOpenArray(a)

proc nestedExternal(arg: Reader) {.used.} =
  var a = @[1]
  let box = Box(pair: Pair(left: arg, right: Reader(data: [])))
  box.pair.left.data = toOpenArray(a)

proc ambiguous(flag: bool) {.used.} =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  let pair = Pair(left: Reader(data: toOpenArray(a)), right: Reader(data: toOpenArray(b)))
  block:
    var selected = pair.left
    if flag: selected = pair.right
    selected.data = toOpenArray(c)
  # Either old field can still be reachable. One also holds c.
  a.add 1
  b.add 1
  c.add 1
  discard pair.left.data.len + pair.right.data.len

proc partial(flag: bool) {.used.} =
  var a = @[1]
  let left = Reader(data: [])
  let right = Reader(data: [])
  block:
    let pair = Pair(left: left, right: right)
    let selected = if flag: pair.left else: pair.right
    selected.data = toOpenArray(a)
  left.data = []
  a.add 2
  discard right.data.len

proc dynamic(i: int) {.used.} =
  var a = @[1]
  let left = Reader(data: [])
  let right = Reader(data: [])
  block:
    let items = [left, right]
    let selected = items[i]
    selected.data = toOpenArray(a)
  left.data = []
  a.add 2
  discard right.data.len

proc nestedAlias() {.used.} =
  var a = @[1]
  let outer = Box(pair: Pair(left: Reader(data: []), right: Reader(data: [])))
  block:
    let p = outer.pair
    let copy = p.left
    copy.data = toOpenArray(a)
  outer.pair.right.data = []
  a.add 2
  discard outer.pair.left.data.len

proc repeated() {.used.} =
  var a = @[1]
  var x = Reader(data: [])
  var y = x
  for i in 0..<2:
    let r = Reader(data: toOpenArray(a))
    if i == 0: x = r
    else: y = r
  y.data = []
  a.add 2
  discard x.data.len

proc tupleBinding() {.used.} =
  var a = @[1]
  let left = Reader(data: [])
  let right = Reader(data: [])
  block:
    var x = Reader(data: [])
    var y = Reader(data: [])
    (x, y) = (left, right)
    x.data = toOpenArray(a)
    discard y.data.len
  a.add 2
  discard left.data.len

proc rotate(box: Box) =
  swap box.pair.left, box.pair.right

proc hiddenUpdate() {.used.} =
  var a = @[1]
  let left = Reader(data: [])
  let right = Reader(data: [])
  block:
    let box = Box(pair: Pair(left: left, right: right))
    rotate(box)
    box.pair.left.data = toOpenArray(a)
  left.data = []
  a.add 2
  discard right.data.len
