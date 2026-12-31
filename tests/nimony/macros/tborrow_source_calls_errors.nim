import deps/mborrowsources

proc test(takeRight: bool) =
  var left = @[1, 2]
  var right = @[3, 4]
  let view = choose(left.toOpenArray(), right.toOpenArray(), takeRight)
  left.add 10
  right.add 11
  discard view.len

test(false)
