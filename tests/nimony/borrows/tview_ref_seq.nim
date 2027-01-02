import std/assertions

type Reader = ref object
  current: openArray[int]
  saved: seq[openArray[int]]

proc save(r: Reader) =
  r.saved.add r.current

proc main() =
  var a = [3, 5]
  let r = Reader(current: toOpenArray(a), saved: @[])
  save(r)
  assert r.saved.len == 1
  assert r.saved[0][1] == 5

main()
