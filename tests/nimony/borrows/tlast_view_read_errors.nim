{.feature: "lastViewRead".}
import std/syncio

proc later() =
  var s = @[10, 20]
  let v = s.toOpenArray()
  s.add 30
  echo v[0]

proc secondReader() =
  var s = @[1, 2]
  let a = s.toOpenArray()
  let b = s.toOpenArray()
  echo a[0]
  s.add 3
  echo b[1]

proc nextIteration() =
  var s = @[1, 2]
  let v = s.toOpenArray()
  for i in 0..1:
    echo v[i]
    s.add 3

proc afterJoin(ok: bool) =
  var s = @[1, 2]
  let v = s.toOpenArray()
  if ok: echo v.len
  s.add 3
  echo v[1]

proc retained() =
  var s = @[1, 2]
  let v = s.toOpenArray()
  let copy = v
  echo v[0]
  s.add 3
  echo copy[1]

proc closureRead() =
  var s = @[1, 2]
  let v = s.toOpenArray()
  proc read() {.closure.} = echo v[1]
  echo v[0]
  s.add 3
  read()

proc deferred() =
  var s = @[1, 2]
  let v = s.toOpenArray()
  defer: echo v[0]
  s.add 3

proc grow(s: var seq[int]): int =
  s.add 3
  result = 1
proc use(a, b: int) = discard
proc arguments() =
  var s = @[1, 2]
  let v = s.toOpenArray()
  use(v[0], grow(s))

later()
secondReader()
nextIteration()
afterJoin(true)
retained()
closureRead()
deferred()
arguments()
