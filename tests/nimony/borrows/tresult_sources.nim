import std/syncio
import deps/mresultsources

proc forward(a, b: var int): var int from b =
  result = second(1, a, b)

proc run() =
  var x = 1
  var y = 2
  forward(x, y) = 7
  echo x, " ", y
  var p = false
  var q = false
  second(0, p, q) = true
  echo p, " ", q
  var a = @[1]
  var b = @[2]
  var c = @[3]
  block:
    let left = window(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), true)
    let right = window(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), false)
    a.add 10
    echo left[0], " ", right[0], " ", a.len
  block:
    let v = last(b.toOpenArray(), c.toOpenArray())
    b.add 4
    echo v[0], " ", b.len
  c.add 5
  echo c.len

run()
