{.feature: "borrowedFields".}

type Reader = object
  value: lent int

proc unwritten() =
  discard Reader()

unwritten()
