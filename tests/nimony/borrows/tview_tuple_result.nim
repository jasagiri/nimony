import std/assertions

func readPart(s: openArray[int]): tuple[item: lent int] =
  result = (item: s[0])

proc writePart(s: MutOpenArray[int]): tuple[item: var int] =
  result = (item: s[0])

func firstChar(s: string): tuple[item: lent char] {.noinline.} =
  result = (item: toOpenArray(s)[0])

func firstValue(s: array[2, int]): tuple[item: lent int] {.noinline.} =
  result = (item: s[0])

proc test() =
  var data = @[2, 3]
  block:
    let saved = readPart(data)
    assert saved.item == 2
  block:
    var saved = writePart(toMutOpenArray(data))
    saved.item = 8
  data.add 7
  assert data[0] == 8
  let short = "ab"
  assert firstChar(short).item == 'a'
  let small = [9, 11]
  assert firstValue(small).item == 9

test()

func mixed(a: var seq[int]): tuple[item: lent int, view: openArray[int]] =
  result = (item: a[0], view: toOpenArray(a))

proc replace() =
  var a = @[3]
  var b = @[5]
  block:
    var x = mixed(a)
    x.view = toOpenArray(b)
    assert x.item == 3
    assert x.view[0] == 5
    x = mixed(b)
    a.add 7
    assert x.item == 5
  b.add 9

replace()
