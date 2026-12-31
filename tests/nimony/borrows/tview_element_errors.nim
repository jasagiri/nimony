# A lent element that is itself a view does not become an owned copy.
proc local(): openArray[int] =
  var a = @[1]
  let views = [toOpenArray(a)]
  let items = toOpenArray(views)
  result = items[0]

proc replace =
  var a = @[1]
  var b = @[2]
  var views = [toOpenArray(a)]
  let other = [toOpenArray(b)]
  var items = toOpenArray(views)
  let part = items[0]
  items = toOpenArray(other)
  views = other
  a.add 3
  discard part[0]

discard local()
replace()
