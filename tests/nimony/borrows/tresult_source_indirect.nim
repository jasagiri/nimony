import std/syncio
import deps/[mresultsources, mindirectsources]

proc run() =
  var x = 1
  var y = 2
  let inferred = second[int]
  inferred(1, x, y) = 7
  echo x, " ", y
  let explicit: Accessor[int] = inferred
  forward(explicit, x, y) = 9
  echo x, " ", y
  let local = proc(a, b: var int): var int from b = result = b
  local(x, y) = 10
  echo x, " ", y
  var a = @[11]
  var b = @[22]
  var c = @[33]
  block:
    let pick: Selector[int] = window[int]
    let left = pick(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), true)
    let right = choose(pick, a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), false)
    a.add 44
    echo left[0], " ", right[0], " ", a.len
  b.add 45
  c.add 46
  echo b.len, " ", c.len

run()
