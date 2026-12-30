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
