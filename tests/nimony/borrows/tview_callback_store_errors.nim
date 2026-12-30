type Task = proc() {.closure.}
type Hooks = object
  before, after: Task

proc idle() = discard
proc install(f: var Task; g: Task) = f = g
proc replace(x: var Hooks; g: Task) = x.before = g

proc main() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var hooks = Hooks(before: idle, after: idle)
  install(hooks.after, grow)
  replace(hooks, grow)
  let view = toOpenArray(data)
  hooks.before()
  hooks.after()
  discard view.len

main()
