import std/assertions

type Task = proc() {.closure.}
type Hooks = object
  before, after: Task

proc idle() = discard
proc install(f: var Task; g: Task) = f = g
proc replace(x: var Hooks; g: Task) = x.before = g

proc main() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var hooks = Hooks(before: grow, after: idle)
  let view = toOpenArray(data)
  install(hooks.before, idle)
  hooks.before()
  replace(hooks, grow)
  hooks.after()
  assert view[0] == 1

main()

proc exchange(a, b: var Task) = swap(b, a)

proc wrapped() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var hooks = Hooks(before: grow, after: idle)
  let view = toOpenArray(data)
  exchange(hooks.before, hooks.after)
  hooks.before()
  assert view.len == 1

wrapped()

proc viaAlias(a, b: var Task) =
  let op = swap[Task]
  op(a, b)

proc aliases() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var hooks = Hooks(before: grow, after: idle)
  let view = toOpenArray(data)
  let op = swap[Task]
  op(hooks.before, hooks.after)
  hooks.before()
  viaAlias(hooks.before, hooks.after)
  hooks.after()
  assert view.len == 1

aliases()

proc maybeSwap(a, b: var Task; flag: bool) =
  if flag: swap(a, b)

proc conditional(flag: bool) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var hooks = Hooks(before: grow, after: idle)
  let view = toOpenArray(data)
  maybeSwap(hooks.before, hooks.after, flag)
  hooks.before = idle
  hooks.before()
  assert view.len == 1

conditional(true)

proc copyOne(a, b: var Task) = a = b

proc copyMutable() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var hooks = Hooks(before: grow, after: idle)
  let view = toOpenArray(data)
  copyOne(hooks.before, hooks.after)
  hooks.before()
  hooks.after()
  assert view.len == 1

copyMutable()
