type Windows = seq[openArray[int]]

iterator local(): Windows =
  var tmp = @[1]
  yield @[toOpenArray(tmp)]

iterator second(a, b: openArray[int]): Windows = yield @[b]
iterator one(a: openArray[int]): Windows = yield @[a]

proc escape =
  var a = @[1]
  var b = @[2]
  for item in local(): discard item.len
  for item in second(a, b): discard item.len

proc save =
  var a = @[1]
  var saved: Windows = @[]
  for item in one(a): saved = item
  a.add 2
  discard saved.len

escape()
save()
