{.feature: "borrowedFields".}

type
  Reader = object
    value: lent int
  Heap = ref object
    value: lent int

proc escape(): Reader =
  var local = 1
  Reader(value: local)

proc copied() =
  var a = 1
  var b = 2
  var r = Reader(value: a)
  let other = r
  r = Reader(value: b)
  a = 4
  discard other.value

proc scoped() =
  var r: Reader
  block:
    var local = 5
    r = Reader(value: local)
  discard r.value

proc indexed() =
  var a = @[1]
  let r = Reader(value: a[0])
  a.add 2
  discard r.value

proc throughRef() =
  var a = 1
  let r = Heap(value: a)
  let alias = r
  a = 2
  discard alias.value

discard escape()
copied()
scoped()
indexed()
throughRef()

type R = object
  field: lent int
  count: int
proc grow(a: var seq[int]): int =
  a.add 11
  result = 1
proc main() =
  var a = @[3, 42]
  let r = R(field: a[1], count: grow(a))
  discard r.field
main()
