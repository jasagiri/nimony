import std/assertions

var shared {.threadvar.}: seq[int]
let stable = [7]

proc read(a: seq[int]): openArray[int] =
  result = toOpenArray(a)

proc viewStable(): openArray[int] =
  toOpenArray(stable)

proc main =
  shared.add 2
  block:
    let v = read(shared)
    assert v[0] == 2
  shared.add 3
  assert shared.len == 2
  assert viewStable()[0] == 7

main()
