import std/assertions

type Reader = ref object
  data: openArray[int]

proc useLocal(target: Reader; flag: bool): int =
  var a = [5, 7]
  var b = [11, 13]
  var current = target
  if flag:
    current = Reader(data: toOpenArray(a))
  else:
    current = Reader(data: toOpenArray(b))
  current.data = toOpenArray(a)
  result = current.data[0]

proc main() =
  var initial = [2, 3]
  let r = Reader(data: toOpenArray(initial))
  assert useLocal(r, true) == 5
  assert useLocal(r, false) == 5
  assert r.data[0] == 2

main()
