# The caller only imports the module declaring the accessors.
import std/syncio
import deps/mborrowsources

proc test(takeRight: bool) =
  var a = 1
  var b = 2
  second(a, b) = 42
  echo a, " ", b
  first(a, b) = 5
  echo a, " ", b
  var x = false
  var y = false
  second(x, y) = true
  echo x, " ", y

  var left = @[10, 20]
  var right = @[30, 40]
  var other = @[0]
  block:
    let view = choose(left.toOpenArray(), right.toOpenArray(), takeRight)
    other.add 9
    echo view[0], " ", other.len
  left.add 99
  right.add 100
  echo left.len, " ", right.len

test(false)
test(true)
