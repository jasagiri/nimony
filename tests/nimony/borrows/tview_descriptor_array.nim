import std/assertions

type Views = array[1, openArray[int]]

func first(x: Views): openArray[int] = x[0]
func asSeq(x: Views): seq[openArray[int]] = @[x[0]]

proc main =
  var a = @[4]
  var b = @[5]
  var saved: openArray[int] = []
  block:
    var x: Views = [toOpenArray(a)]
    saved = first(x)
    let y = asSeq(x)
    x = [toOpenArray(b)]
    assert y[0][0] == 4
    assert addr(y[0][0]) == addr(a[0])
  assert addr(saved[0]) == addr(a[0])
  b.add 6

main()

proc replace =
  var a = @[1]
  var b = @[2]
  var views = [toOpenArray(a)]
  let other = [toOpenArray(b)]
  var items = toOpenArray(views)
  let part = items[0]
  items = toOpenArray(other)
  views = other
  assert addr(part[0]) == addr(a[0])
  assert items[0][0] == 2
  assert views[0][0] == 2

replace()
