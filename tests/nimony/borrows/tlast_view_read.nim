{.feature: "lastViewRead".}
import std/syncio

proc last() =
  var s = @[10, 20]
  let v = s.toOpenArray()
  echo v[0]
  s.add 30
  echo s.len

proc choose(which: bool) =
  var s = @[4, 5]
  let v = s.toOpenArray()
  let n = v[0]
  if which:
    echo v[1]
  else:
    echo v.len
  s.add n
  echo s[2]

proc afterLoop() =
  var s = @[6, 7]
  let v = s.toOpenArray()
  for i in 0..1:
    echo v[i]
  s.add 8
  echo s[2]

proc twoReaders() =
  var s = @[1, 2]
  let a = s.toOpenArray()
  let b = s.toOpenArray()
  let x = a[0]
  let y = b[1]
  s.add x + y
  echo s[2]

last()
choose(true)
choose(false)
afterLoop()
twoReaders()
