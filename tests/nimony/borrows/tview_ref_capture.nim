import std/assertions

type
  Reader = ref object
    data: openArray[int]
  Callback = proc(): int {.closure.}

proc read(r: Reader): int =
  proc last(): int {.closure.} = r.data[1]
  let f = last
  result = f()

proc main() =
  var a = @[3, 7]
  block:
    let r = Reader(data: toOpenArray(a))
    proc first(): int {.closure.} = r.data[0]
    assert first() + read(r) == 10
  a.add 11
  assert a[2] == 11

main()

proc keepOwner(): Callback =
  let data = @[7]
  result = proc(): int {.closure.} =
    let r = Reader(data: toOpenArray(data))
    result = r.data[0]

proc clearCaptured =
  var a = @[2]
  let r = Reader(data: toOpenArray(a))
  proc reset() {.closure.} = r.data = []
  reset()
  assert r.data.len == 0

proc copied(r: Reader): Callback =
  let n = r.data.len
  result = proc(): int {.closure.} = n

assert keepOwner()() == 7
clearCaptured()
assert copied(Reader(data: [1, 2]))() == 2
