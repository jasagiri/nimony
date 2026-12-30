# Rebinding a writable descriptor leaves the slice on its original storage.
import std/assertions

proc main =
  var a = @[1, 2]
  var b = @[3]
  var v = toMutOpenArray(a)
  let part = v.toMutOpenArray(1, 1)
  v = toMutOpenArray(b)
  part[0] = 4
  v[0] = 5
  assert a[1] == 4
  assert b[0] == 5

main()
