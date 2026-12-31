import std/borrowregions

proc run(first, past: int) =
  var data = @[1, 2]
  var root = data.borrowMut()
  let part = root.reborrow(first, past)
  discard part.len

run(2, 1)
