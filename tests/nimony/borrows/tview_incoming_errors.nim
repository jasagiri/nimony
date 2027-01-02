# What an object owns is replaced with the object, so a view of it is not safe.

type
  Reader = object
    data: openArray[int]
  Mixed = object
    own: array[2, int]
    view: openArray[int]
  Mixes = ref object
    first, second: Mixed
  Node = ref object
    data: openArray[int]
    own: seq[int]
  Nodes = ref object
    first, second: Node

proc node(): Node = Node(data: [], own: @[1])

proc mixed(m: Mixes) =
  let v = toOpenArray(m.first.own)
  m.first = Mixed(own: [3, 4], view: [])
  discard v[0]

proc assigned(n: Nodes) =
  let v = toOpenArray(n.first.own)
  n.first = node()
  discard v[0]

proc swapped(n: Nodes) =
  let v = toOpenArray(n.first.own)
  swap n.first, n.second
  discard v[0]

proc held(n: Nodes) =
  let r = Reader(data: toOpenArray(n.first.own))
  n.first = node()
  discard r.data[0]

# The view that is put there is checked as before.
proc escapes(n: Nodes) =
  let s = @[1]
  n.first.data = toOpenArray(s)
  let copy = n.first
  n.second = copy

let m = Mixed(own: [1, 2], view: [])
mixed Mixes(first: m, second: m)
let n = Nodes(first: node(), second: node())
assigned n
swapped n
held n
escapes n
