import deps/mborrowsources

proc next(i: var int): int =
  result = i
  inc i

proc test(takeRight: bool) =
  var i = 0
  var a = [1, 2]
  var b = [3, 4]
  second(a[next(i)], b[next(i)]) = 8

test(false)
