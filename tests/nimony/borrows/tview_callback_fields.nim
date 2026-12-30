import std/assertions

type
  Task = proc() {.closure.}
  Hooks = object
    left, right: Task

proc main =
  var a = @[1]
  var b = @[2]
  proc growA() {.closure.} = a.add 4
  proc growB() {.closure.} = b.add 5
  let x = Hooks(left: growA, right: growB)
  let fs: array[2, Task] = [growA, growB]
  let v = toOpenArray(a)
  x.right()
  fs[1]()
  assert v.len == 1
  assert b.len == 3

main()
