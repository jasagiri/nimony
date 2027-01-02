import std/assertions

type
  Task = proc() {.closure.}
  Pair = tuple[left, right: Task]
  Jobs = array[2, Pair]

proc main() =
  var a = @[1]
  var b = @[2]
  proc p() {.closure.} = a.add 4
  proc q() {.closure.} = b.add 5

  var pair: (Task, Task) = (p, q)
  let invoke = proc() {.closure.} = pair[0]()
  block:
    let v = toOpenArray(b)
    invoke()
    assert a.len == 2
    assert v[0] == 2

  var jobs: Jobs = [(left: p, right: q), (left: q, right: p)]
  var calls = 0
  proc index(): int {.closure.} =
    inc calls
    result = 1
  let nested = proc() {.closure.} = jobs[index()].left()
  nested()
  assert calls == 1
  assert b.len == 2
  assert a.len == 2

main()
