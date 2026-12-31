import std/borrowed

proc heldCell =
  var cell = initScalar(1)
  let b = cell.borrow
  cell = initScalar(2)
  discard b.get

proc heldSeq =
  var s = @[1, 2]
  let b = s.borrowAt(1)
  s.add 3
  discard b.get

proc escape(): Borrowed[int] =
  let local = initScalar(1)
  local.borrow
