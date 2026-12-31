{.feature: "borrowedFields".}

type Reader = object
  value: lent int

proc mutablePointer() =
  var n = 1
  var p = addr n
  let alias = p
  discard Reader(value: alias[])

proc unknownPointer(p: ptr int) =
  let alias = p
  discard Reader(value: alias[])
