import std/assertions

type Reader = ref object
  data, backup: openArray[int]
  pos: int

proc restore(r: Reader) =
  r.data = r.backup
  r.pos = 0

proc main() =
  var a = [1, 3]
  var b = [5, 7]
  let r = Reader(data: toOpenArray(a), backup: toOpenArray(b), pos: 1)
  let alias = r
  alias.data = toOpenArray(b)
  assert r.data[0] == 5
  alias.data = toOpenArray(a)
  assert r.data[0] == 1
  restore(r)
  assert r.pos == 0
  assert r.data[0] == 5

main()
