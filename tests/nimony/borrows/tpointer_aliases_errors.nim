# A pointer can have several names. Freeze a loan at the storage it
# designates and join possible targets, including through loops.
type
  Slots = object
    left, right: openArray[int]
  Pair = object
    left, right: seq[int]
  Node = ref object
    data: seq[int]

proc append(p: ptr seq[int]) =
  let alias = p
  alias[].add 2

proc choose(p, q: ptr seq[int]; flag: bool): ptr seq[int] =
  if flag: p else: q

proc copiedAndRedirected() =
  var a = @[1]
  var b = @[2]
  var p = addr a
  let q = p
  let v = q[].toOpenArray()
  p = addr b
  p[].add 3
  a.add 4
  append(q)
  discard v[0]

proc pointerToPointer() =
  var a = @[1]
  var b = @[2]
  var p = addr a
  let cell = addr p
  cell[] = addr b
  let v = b.toOpenArray()
  a.add 3
  cell[][].add 4
  discard v[0]

proc aggregateAndCast(i: int) =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  let choices = [(addr a, addr c), (addr b, addr c)]
  let erased = cast[pointer](choices[i][0])
  let p = cast[ptr seq[int]](erased)
  let v = p[].toOpenArray()
  a.add 4
  b.add 4
  c.add 4
  discard v[0]

proc returnedPointer(flag: bool) =
  var a = @[1]
  var b = @[2]
  let p = choose(addr a, addr b, flag)
  let v = p[].toOpenArray()
  a.add 3
  b.add 3
  discard v[0]

proc selectedField() =
  var pair = Pair(left: @[1], right: @[2])
  let p = addr pair
  let q = p
  let v = pair.left.toOpenArray()
  q.right.add 3
  q.left.add 4
  discard v[0]

proc writeSlot(flag: bool) =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  var h = Slots(left: a, right: b)
  let p = if flag: addr h.left else: addr h.right
  p[] = c.toOpenArray()
  a.add 4
  b.add 4
  c.add 4
  discard h.left.len + h.right.len

proc copySlot() =
  var a = @[1]
  var h = Slots(left: a, right: [])
  let p = addr h
  let v = p.left
  h.left = []
  a.add 2
  discard v[0]

proc loopCarried() =
  var a = @[1]
  var b = @[2]
  var p = addr a
  for i in 0 .. 1:
    let v = p[].toOpenArray()
    b.add 3
    discard v[0]
    p = addr b

proc rawArray() =
  var a = @[1, 2]
  let p = cast[ptr UncheckedArray[int]](addr a[0])
  let q = p
  let v = q.toOpenArray(0, 1)
  a.add 3
  discard v[0]

proc throughRef() =
  var r = Node(data: @[1])
  let old = r
  let p = addr r.data
  r = Node(data: @[2])
  let v = p[].toOpenArray()
  r.data.add 3
  old.data.add 4
  discard v[0]

proc capture() =
  var a = @[1]
  let p = addr a
  proc update() {.closure.} =
    let q = p
    q[].add 2
  let v = a.toOpenArray()
  update()
  discard v[0]

proc parameter(p: ptr seq[int]) =
  let q = p
  let v = q[].toOpenArray()
  p[].add 1
  discard v[0]

proc storeInCaller(p: ptr Slots) =
  var a = @[1]
  let q = p
  q.left = a.toOpenArray()

proc escape(): openArray[int] =
  var a = @[1]
  let p = addr a
  result = p[].toOpenArray()

proc shiftedInput(p: var ptr seq[int]; q: ptr seq[int]) =
  let old = p
  let v = old[].toOpenArray()
  p = q
  p[].add 1
  old[].add 2
  discard v[0]

proc opaqueArray(p: ptr UncheckedArray[int]) =
  let q = p
  let v = q.toOpenArray(0, 1)
  p[0] = 3
  discard v[0]

proc throughCall(p: ptr seq[int]) =
  let q = p
  let v = p[].toOpenArray()
  append(q)
  discard v[0]

proc selected(p: ptr Pair): ptr seq[int] = addr p.left
proc appendRight(p: ptr Pair) =
  let q = addr p.right
  q[].add 3

proc fieldResult() =
  var pair = Pair(left: @[1], right: @[2])
  let p = selected(addr pair)
  let v = p[].toOpenArray()
  appendRight(addr pair)
  pair.left.add 4
  discard v[0]

proc addressArgument() =
  var a = @[1]
  let v = a.toOpenArray()
  append(addr a)
  discard v[0]

type
  Box = ref object
    target: ptr seq[int]
  Reader = ref object
    view: openArray[int]

proc changePointerField() =
  var a = @[1]
  var b = @[2]
  let box = Box(target: addr a)
  let alias = box
  box.target = addr b
  let v = alias.target[].toOpenArray()
  a.add 3
  b.add 4
  discard v[0]

proc changeRef() =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  var r = Reader(view: a)
  let old = r
  let p = addr r.view
  r = Reader(view: b)
  p[] = c.toOpenArray()
  a.add 4
  b.add 4
  c.add 4
  discard old.view.len + r.view.len

proc replaceSlot(dst: ptr ptr seq[int]; value: ptr seq[int]) = dst[] = value

proc indirectUpdate() =
  var a = @[1]
  var b = @[2]
  var p = addr a
  let slot = addr p
  replaceSlot(slot, addr b)
  let v = p[].toOpenArray()
  a.add 1
  b.add 2
  discard v[0]

proc appendEither(p: ptr Pair; flag: bool) =
  var q = addr p.left
  if flag: q = addr p.right
  q[].add 1

proc conditionalWrite(flag: bool) =
  var pair = Pair(left: @[1], right: @[2])
  let p = addr pair
  let v = p.left.toOpenArray()
  appendEither(p, flag)
  discard v[0]

type Link = ref object
  data: ptr seq[int]
  next, prev: nil Link

proc list() =
  # The reference cycle must not create an unbounded set of slot paths.
  var data = @[1]
  var head: nil Link = nil
  for i in 1 .. 3:
    let node: nil Link = Link(data: addr data)
    if node == nil: return
    if head != nil: head.prev = node
    node.next = head
    head = node
  if head == nil: return
  let v = head.data[].toOpenArray()
  data.add 2
  discard v.len
