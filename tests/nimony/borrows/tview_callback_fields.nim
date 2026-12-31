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

proc noop() = discard

proc replace =
  var a = @[1]
  proc grow() {.closure.} = a.add 2
  var hooks = Hooks(left: grow, right: noop)
  hooks.left = noop
  let v = toOpenArray(a)
  hooks.left()
  assert v.len == 1

replace()

proc afterScope =
  var a = @[1]
  proc grow() {.closure.} = a.add 2
  var f: Task = noop
  block:
    var hooks = Hooks(left: grow, right: grow)
    proc invoke() {.closure.} = hooks.left()
    f = invoke
    hooks.left = noop
  let v = toOpenArray(a)
  f()
  assert v.len == 1

afterScope()

proc exchange =
  var a = @[1]
  proc grow() {.closure.} = a.add 2
  var hooks = Hooks(left: grow, right: noop)
  let v = toOpenArray(a)
  swap(hooks.left, hooks.right)
  hooks.left()
  assert v.len == 1

exchange()
