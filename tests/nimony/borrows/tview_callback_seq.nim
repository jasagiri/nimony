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
