# Project a nested field across a dynamic index. Neither the sibling
# field nor an overwritten source travels with the copied descriptor.
import std/syncio

type Entry = object
  data, extra: openArray[int]

proc run(i: int) =
  var old = @[1]
  var fresh = @[2]
  var side = @[3]
  let selected = block:
    var rows = [Entry(data: old, extra: side), Entry(data: fresh, extra: side)]
    rows[0].data = fresh
    rows[i].data
  old.add 4
  side.add 5
  echo selected[0]

run(0)
run(1)
