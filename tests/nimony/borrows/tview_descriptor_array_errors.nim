type Views = array[1, openArray[int]]

func first(x: Views): openArray[int] = x[0]
func slots(x: Views): openArray[openArray[int]] = toOpenArray(x)

proc copy =
  var a = @[1]
  var b = @[2]
  var x: Views = [toOpenArray(a)]
  let y = first(x)
  x = [toOpenArray(b)]
  a.add 3
  discard y.len

proc borrowSlots =
  var a = @[1]
  var b = @[2]
  var x: Views = [toOpenArray(a)]
  let y = slots(x)
  x = [toOpenArray(b)]
  discard y.len

copy()
borrowSlots()
