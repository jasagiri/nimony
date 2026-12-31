type Holder = object
  left, right: openArray[int]

proc update(h: var Holder) = h.right = h.left

proc spread =
  var a = @[1]
  var h = Holder(left: toOpenArray(a), right: [])
  update(h)
  h.left = []
  a.add 2
  discard h.right[0]

proc indexed(i: range[0..1]) =
  var a = @[1]
  var h = [Holder(left: toOpenArray(a), right: []), Holder(left: [], right: [])]
  update(h[i])
  h[0].left = []
  a.add 2
  discard h[0].right.len

spread()
indexed(0)
