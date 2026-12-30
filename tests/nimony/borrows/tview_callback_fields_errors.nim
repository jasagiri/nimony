type
  Task = proc() {.closure.}
  Hooks = object
    left, right: Task

proc noop() = discard

proc main =
  var a = @[1]
  proc grow() {.closure.} = a.add 4
  let pair = (Hooks(left: grow, right: noop), 2)
  let fs: array[2, Task] = [grow, noop]
  let v = toOpenArray(a)
  pair[0].left()
  fs[0]()
  discard v.len

main()

proc replace =
  var a = @[1]
  var hooks = Hooks(left: noop, right: noop)
  hooks.left = proc() {.closure.} = a.add 2
  hooks.right = hooks.left
  hooks.left = noop
  let v = toOpenArray(a)
  hooks.right()
  discard v.len

replace()
