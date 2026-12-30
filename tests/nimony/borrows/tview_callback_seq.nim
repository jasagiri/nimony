import std/assertions

type Task = proc() {.closure.}
type Hooks = object
  before, after: Task

proc idle() = discard

proc main() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let view = toOpenArray(data)
  let hooks = @[Hooks(before: grow, after: idle), Hooks(before: idle, after: grow)]
  let saved = hooks[1].before
  hooks[0].after()
  saved()
  assert view.len == 1

main()

type Pending = object
  tasks: seq[Task]

proc stores() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var tasks: seq[Task] = @[grow, idle]
  var pending = Pending(tasks: @[])
  let view = toOpenArray(data)
  tasks[0] = idle
  pending.tasks.add grow
  tasks[0]()
  tasks[1]()
  assert view.len == 1

stores()

proc remove() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks: seq[Task] = @[grow, nop]
  let view = toOpenArray(data)
  tasks.delete(0)
  tasks[0]()
  tasks.shrink(0)
  tasks.add idle
  tasks[0]()
  assert view.len == 1

remove()

proc append() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop]
  if tasks.len == 0: return
  let view = toOpenArray(data)
  tasks.add grow
  tasks[0]()
  assert view.len == 1

append()

proc takeLast() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks: seq[Task] = @[nop, grow]
  let view = toOpenArray(data)
  let saved {.used.} = tasks.pop()
  tasks[0]()
  assert view.len == 1

takeLast()

proc readSlice() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  let h = @[nop, grow]
  let view = toOpenArray(data)
  h[^2]()
  let slice = toOpenArray(h, 0, 0)
  slice[0]()
  assert view.len == 1

readSlice()

proc updateSlice() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var tasks: seq[Task] = @[grow, idle]
  let view = toOpenArray(data)
  block:
    let v = toMutOpenArray(tasks)
    v[0] = idle
    v[1] = grow
    v[0]()
  tasks[0]()
  assert view.len == 1

updateSlice()

proc nested() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var tasks = @[Hooks(before: idle, after: idle), Hooks(before: idle, after: idle)]
  tasks[1].before = grow
  block:
    let w = toMutOpenArray(tasks)
    w[0].after = grow
  let view = toOpenArray(data)
  tasks[0].before()
  tasks[1].after()
  assert view.len == 1

nested()

proc moved() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var tasks: seq[Task] = @[grow, idle]
  let view = toOpenArray(data)
  let saved = move(tasks)
  saved[1]()
  assert view.len == 1

moved()

proc runFirst(tasks: seq[Task]) = tasks[0]()
proc runSecond(tasks: openArray[Task]) = tasks[1]()

proc throughArgument() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  let tasks = @[nop, grow]
  let other = @[grow, nop]
  let view = toOpenArray(data)
  runFirst(tasks)
  runSecond(other)
  assert view.len == 1

throughArgument()

proc selectTask() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  proc first(tasks: seq[Task]): Task = tasks[0]
  let nop: Task = idle
  var tasks = @[nop, grow]
  let view = toOpenArray(data)
  let saved = first(tasks)
  tasks[0] = grow
  saved()
  assert view.len == 1

selectTask()

proc removeFast() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[grow, nop, nop]
  let view = toOpenArray(data)
  tasks.del(0)
  tasks[0]()
  assert view.len == 1

removeFast()

proc dynamic(i: int) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, grow]
  let u = toMutOpenArray(tasks)
  let view = toOpenArray(data)
  u[1] = nop
  u[i]()
  assert view.len == 1

dynamic(1)

proc withinSlice(i: int) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  let tasks: array[2..4, Task] = [grow, nop, nop]
  let view = toOpenArray(data)
  let u = toOpenArray(tasks, 3, 4)
  let w = u
  w[i]()
  assert view.len == 1

withinSlice(0)

proc afterInit() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, nop]
  let view = toOpenArray(data)
  tasks.add grow
  if tasks.len > 1: tasks[1]()
  assert view.len == 1

afterInit()

proc removeThenPop() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[grow, nop, nop]
  let view = toOpenArray(data)
  tasks.delete(1)
  let saved = tasks.pop()
  saved()
  assert view.len == 1

removeThenPop()

proc callAt(tasks: MutOpenArray[Task]; i: int) = tasks[i]()
proc takeAt(tasks: openArray[Task]; i: int): Task = tasks[i]

proc throughIndex(i: int) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, nop]
  let view = toOpenArray(data)
  let u = toMutOpenArray(tasks)
  u[1] = grow
  let saved = takeAt(u, 0)
  saved()
  callAt(u, 0)
  assert view.len == 1

throughIndex(1)

proc descriptor() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, grow]
  var u = toMutOpenArray(tasks)
  let view = toOpenArray(data)
  u[0] = grow
  u[1] = nop
  u[1]()
  assert view.len == 1

descriptor()

proc either(tasks: openArray[Task]; flag: bool) =
  if flag: tasks[0]()
  else: tasks[1]()

proc choose(flag: bool) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[grow, nop, nop]
  let u = toMutOpenArray(tasks, 1, 2)
  let view = toOpenArray(data)
  u[1] = nop
  either(u, flag)
  assert view.len == 1

choose(false)

proc rebindSlice(i: int) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[grow, nop, nop]
  var u = toMutOpenArray(tasks, 0, 1)
  u = toMutOpenArray(tasks, 1, 2)
  let view = toOpenArray(data)
  u[i]()
  u[1]()
  assert view.len == 1

rebindSlice(1)
