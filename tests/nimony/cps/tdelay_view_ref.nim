import std/assertions

type
  Reader = ref object
    data: openArray[int]
  Owned = ref object
    data: seq[int]

proc read(r: Reader) {.passive.} =
  assert r.data[1] == 4

proc consume(o: Owned) {.passive.} =
  read(Reader(data: toOpenArray(o.data)))

proc driver() {.passive.} =
  var task: Continuation
  block:
    var a = @[3, 4]
    block:
      let r = Reader(data: toOpenArray(a))
      read(r)
    task = delay(consume(Owned(data: a)))
  complete(task)

driver()
