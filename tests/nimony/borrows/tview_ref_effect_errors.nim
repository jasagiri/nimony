type Reader = ref object
  left, right: openArray[int]

proc remember(r: Reader; flag: bool) =
  if flag: r.right = r.left

proc throughAlias(flag: bool) {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  var c = @[5, 6]
  let r = Reader(left: toOpenArray(a), right: toOpenArray(b))
  block:
    let alias = r
    remember(alias, flag)
  r.left = toOpenArray(c)
  a.add 7
  b.add 8
  discard r.right.len

proc unknown(fn: proc(r: Reader)) {.used.} =
  var x = @[1, 2]
  var y = @[3, 4]
  var z = @[5, 6]
  let r = Reader(left: toOpenArray(x), right: toOpenArray(y))
  fn(r)
  r.left = toOpenArray(z)
  x.add 7
  y.add 8
  discard r.right.len

type Linked = ref object
  left, right: openArray[int]
  next: nil Linked

proc viaNext(r: Linked) =
  let n = r.next
  if n != nil: n.right = n.left

proc cycle() {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  let r = Linked(left: toOpenArray(a), right: toOpenArray(b), next: nil)
  r.next = r
  viaNext(r)
  r.left = []
  a.add 7
  discard r.right.len

proc whole(r: sink Reader) =
  r[] = Reader(left: r.left, right: r.left)[]

proc relay(r: Reader): Reader =
  whole(r)
  result = r

proc forwarded() {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  let r = Reader(left: toOpenArray(a), right: toOpenArray(b))
  discard relay(relay(r))
  r.left = []
  a.add 7
  discard r.right.len

proc failing(r: Reader) {.raises.} =
  r.right = r.left
  raise Failure

proc raising() {.used.} =
  var a = @[1, 2]
  var b = @[3, 4]
  let r = Reader(left: toOpenArray(a), right: toOpenArray(b))
  var raised = false
  try: failing(r)
  except: raised = true
  r.left = []
  a.add 7
  discard r.right.len
