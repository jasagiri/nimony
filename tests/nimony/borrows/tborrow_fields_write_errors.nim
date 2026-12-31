{.feature: "borrowedFields".}

type
  Reader = object
    value: lent int
  Heap = ref object
    value: lent int

proc run =
  var a = 1
  var r = Reader(value: a)
  r.value = 2
  inc r.value
  let h = Heap(value: a)
  h.value = 3
  discard Reader(value: a + 1)

run()
