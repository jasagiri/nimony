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
