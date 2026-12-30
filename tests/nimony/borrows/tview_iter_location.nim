import std/assertions

type Window = openArray[int]

iterator twice(part: Window): Window =
  yield part
  yield part

iterator writable(part: MutOpenArray[int]): MutOpenArray[int] =
  yield part

proc select(calls: var int): int =
  inc calls
  result = 1

proc main() =
  var a = [3, 5]
  var b = [7, 11]
  block:
    let views: array[bool, Window] = [toOpenArray(a), toOpenArray(b)]
    var sum = 0
    for v in twice(views[false]):
      sum += v[0]
    assert sum == 6
  block:
    var calls = 0
    let views = [toMutOpenArray(a), toMutOpenArray(b)]
    for v in writable(views[select(calls)]):
      v[0] += v[1]
    assert calls == 1
  assert a[0] == 3
  assert b[0] == 18

main()
