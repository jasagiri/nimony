# An address describes a storage location. Taking it alone does not
# forbid writes, and changing a pointer does not move an existing view.
import std/syncio

type
  Pair = object
    left, right: seq[int]
  Slots = object
    left, right: openArray[int]
  Node = ref object
    data: seq[int]

proc length(p: ptr seq[int]): int = p[].len
proc appendRight(p: ptr Pair) = p.right.add 3

proc readAndRedirect() =
  var a = @[1]
  var b = @[2]
  var p = addr a
  let q = p
  a.add 3
  p[].add 4
  block:
    let v = q[].toOpenArray()
    p = addr b
    p[].add 5
    echo v[0], " ", length(q), " ", b.len
  q[].add 6
  echo a.len

proc separateFields() =
  var pair = Pair(left: @[7], right: @[8])
  let p = addr pair
  let v = p.left.toOpenArray()
  appendRight(p)
  pair.right.add 9
  echo v[0], " ", pair.right.len

proc replaceSlot(flag: bool) =
  var old = @[10]
  var fresh = @[11]
  var side = @[12]
  var h = Slots(left: old, right: side)
  let p = if flag: addr h.left else: addr h.left
  p[] = fresh.toOpenArray()
  old.add 13
  let q = addr h
  let saved = q.left
  q.right = []
  side.add 14
  echo saved[0], " ", old.len, " ", side.len

proc keepReferent() =
  var r = Node(data: @[15])
  let saved = r
  let p = addr r.data
  r = Node(data: @[16])
  let v = p[].toOpenArray()
  r.data.add 17
  echo v[0], " ", saved.data.len, " ", r.data.len

proc walk(first: ptr int; n: int): int =
  # Repeated shifts of an unknown address must reach a fixed point.
  result = 0
  var p = first
  for i in 0 ..< n:
    result += p[]
    p = addr cast[ptr UncheckedArray[int]](p)[1]

readAndRedirect()
separateFields()
replaceSlot(true)
keepReferent()
var values = [1, 2, 3, 4]
echo walk(addr values[0], 3)

proc replace(p: var ptr seq[int]; q: ptr seq[int]) = p = q

proc updatePointer() =
  var a = @[18]
  var b = @[19]
  var p = addr a
  let v = p[].toOpenArray()
  replace(p, addr b)
  p[].add 20
  echo v[0], " ", b.len

updatePointer()
