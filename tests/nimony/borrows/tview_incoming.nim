import std/assertions

# A view copied out of a parameter borrows what the parameter's view borrows.
# Another view put in its place leaves the copy intact.

type
  Reader = object
    data: openArray[int]
  Pair = object
    left, right: Reader
  Box = ref object
    pair: Pair

proc clear(r: var Reader) = r = Reader(data: [])

proc rotate(box: Box) =
  let old = box.pair.left
  swap box.pair.left, box.pair.right
  swap box.pair.left, box.pair.right
  (box.pair.left, box.pair.right) = (box.pair.right, box.pair.left)
  assert old.data.len == 1
  assert box.pair.left.data.len == 2
  assert box.pair.right.data.len == 1

proc replace(pair: var Pair) =
  let old = pair.left
  pair.left = pair.right
  clear pair.right
  assert pair.right.data.len == 0
  pair = Pair(left: old, right: pair.left)

proc views =
  let a = [1]
  let b = [2, 3]
  rotate Box(pair: Pair(left: Reader(data: a), right: Reader(data: b)))
  var pair = Pair(left: Reader(data: a), right: Reader(data: b))
  replace pair
  assert pair.left.data[0] == 1
  assert pair.right.data[1] == 3

views()

# A copy of a ref keeps the object, whatever replaces the ref it came from.
type
  Node = ref object
    data: openArray[int]
    own: seq[int]
  Nodes = ref object
    first, second: Node

proc node(x: int): Node =
  result = Node(data: [], own: @[])
  for i in 0..<100: result.own.add x

proc refs(nodes: Nodes) =
  let old = nodes.first
  swap nodes.first, nodes.second
  nodes.second = node(3)
  swap nodes.first, nodes.second
  for i in 0..<old.own.len: assert old.own[i] == 1
  assert nodes.first.own[0] == 3
  assert nodes.second.own[0] == 2

refs Nodes(first: node(1), second: node(2))
