{.feature: "lastViewRead".}

proc readLater() =
  var data = @[1, 2]
  let p = addr data
  let alias = p
  let view = alias[].toOpenArray()
  data.add 3
  discard view[0]
