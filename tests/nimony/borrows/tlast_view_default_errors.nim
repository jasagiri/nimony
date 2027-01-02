import std/syncio

proc baseline() =
  var s = @[10, 20]
  let v = s.toOpenArray()
  echo v[0]
  s.add 30

baseline()
