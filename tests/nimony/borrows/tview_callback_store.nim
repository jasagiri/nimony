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

proc put(hooks: var Hooks; task: Task; flag: bool) =
  if flag: hooks.before = task

proc choose(f: var Task; x, y: Task; flag: bool) =
  if flag: f = x
  else: f = y

proc select(flag: bool) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var f: Task = grow
  var hooks = Hooks(before: idle, after: idle)
  let view = toOpenArray(data)
  put(hooks, grow, flag)
  hooks.after()
  choose(f, idle, hooks.after, flag)
  f()
  assert view.len == 1

select(true)

proc callTask(f: var Task) = f()
proc callBefore(hooks: var Hooks) = hooks.before()

proc invokeMutable() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var hooks = Hooks(before: idle, after: grow)
  let view = toOpenArray(data)
  callTask(hooks.before)
  callBefore(hooks)
  assert view.len == 1

invokeMutable()

proc captured() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  proc clear() {.closure.} = discard
  var hooks = Hooks(before: grow, after: grow)
  proc putFirst(f: Task) {.closure.} = hooks.before = f
  proc putLast() {.closure.} = hooks.after = clear
  let op = putLast
  let view = toOpenArray(data)
  putFirst(idle)
  op()
  hooks.before()
  hooks.after()
  assert view.len == 1

captured()

proc inBranch(flag: bool) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var hooks = Hooks(before: idle, after: idle)
  proc update() {.closure.} =
    if flag: hooks.before = grow
  update()
  let view = toOpenArray(data)
  hooks.after()
  assert view.len == 1

inBranch(true)

proc rotate(a, b, c: var Task) =
  let saved = a
  a = b
  b = c
  c = saved

proc rotation() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var tasks: array[3, Task] = [grow, idle, idle]
  let view = toOpenArray(data)
  rotate(tasks[0], tasks[1], tasks[2])
  tasks[0]()
  tasks[1]()
  assert view.len == 1

rotation()
