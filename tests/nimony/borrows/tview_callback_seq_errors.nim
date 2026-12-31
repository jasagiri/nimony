type Task = proc() {.closure.}
type Hooks = object
  before, after: Task

proc idle() = discard

proc main() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let view = toOpenArray(data)
  let hooks = @[Hooks(before: grow, after: idle), Hooks(before: idle, after: grow)]
  let saved = hooks[1].after
  hooks[0].before()
  saved()
  discard view.len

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
  tasks[1] = grow
  pending.tasks.add grow
  tasks[1]()
  pending.tasks[0]()
  discard view.len

stores()

proc remove() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks: seq[Task] = @[nop, grow]
  let view = toOpenArray(data)
  tasks.delete(0)
  tasks[0]()
  tasks.shrink(0)
  tasks.add idle
  tasks[0]()
  discard view.len

remove()

proc append() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop]
  let view = toOpenArray(data)
  tasks.add grow
  tasks[1]()
  discard view.len

append()

proc takeLast() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks: seq[Task] = @[nop, grow]
  let view = toOpenArray(data)
  let saved = tasks.pop()
  saved()
  discard view.len

takeLast()

proc readSlice() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  let h = @[nop, grow]
  let view = toOpenArray(data)
  h[^1]()
  let slice = toOpenArray(h, 1, 1)
  slice[0]()
  discard view.len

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
    v[1]()
  tasks[1]()
  discard view.len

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
  tasks[1].before()
  tasks[0].after()
  discard view.len

nested()

proc moved() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var tasks: seq[Task] = @[grow, idle]
  let view = toOpenArray(data)
  let saved = move(tasks)
  saved[0]()
  discard view.len

moved()

proc runFirst(tasks: seq[Task]) = tasks[0]()
proc runSecond(tasks: openArray[Task]) = tasks[1]()

proc throughArgument() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  let tasks = @[grow, nop]
  let other = @[nop, grow]
  let view = toOpenArray(data)
  runFirst(tasks)
  runSecond(other)
  discard view.len

throughArgument()

proc selectTask() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  proc first(tasks: seq[Task]): Task = tasks[0]
  let nop: Task = idle
  var tasks = @[grow, nop]
  let view = toOpenArray(data)
  let saved = first(tasks)
  tasks[0] = idle
  saved()
  discard view.len

selectTask()

proc removeFast() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, nop, grow]
  let view = toOpenArray(data)
  tasks.del(0)
  tasks[0]()
  discard view.len

removeFast()

proc dynamic(i: int) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, nop]
  let u = toMutOpenArray(tasks)
  let view = toOpenArray(data)
  u[1] = grow
  u[i]()
  discard view.len

dynamic(1)

proc withinSlice(i: int) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  let tasks: array[2..4, Task] = [nop, grow, nop]
  let view = toOpenArray(data)
  let u = toOpenArray(tasks, 3, 4)
  let w = u
  w[i]()
  discard view.len

withinSlice(0)

proc afterInit() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, nop]
  let view = toOpenArray(data)
  tasks.add grow
  if tasks.len > 0: tasks[0]()
  discard view.len

afterInit()

proc removeThenPop(flag: bool) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, grow]
  let view = toOpenArray(data)
  if flag: tasks.delete(1)
  let saved = tasks.pop()
  saved()
  discard view.len

removeThenPop(false)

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
  let saved = takeAt(u, i)
  saved()
  callAt(u, i)
  discard view.len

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
  u[0]()
  discard view.len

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
  u[1] = grow
  either(u, flag)
  discard view.len

choose(false)

proc rebindSlice(i: int) =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let nop: Task = idle
  var tasks = @[nop, nop, grow]
  var u = toMutOpenArray(tasks, 0, 1)
  u = toMutOpenArray(tasks, 1, 2)
  let view = toOpenArray(data)
  u[i]()
  u[1]()
  discard view.len

rebindSlice(1)
