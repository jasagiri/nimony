{.feature: "borrowedFields".}

type Reader = object
  value: lent int

proc writeOwner() =
  var value = 1
  let p = addr value
  let alias = p
  let r = Reader(value: alias[])
  value = 2
  discard r.value

proc escape(): Reader =
  var value = 1
  let p = addr value
  let alias = p
  Reader(value: alias[])
