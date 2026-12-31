# An unknown index cannot prove the original field was replaced.
type Entry = object
  data: openArray[int]

proc run(i: int) =
  var old = @[1]
  var fresh = @[2]
  var rows = [Entry(data: old), Entry(data: fresh)]
  rows[i].data = fresh
  old.add 4
  discard rows[0].data.len

run(1)
