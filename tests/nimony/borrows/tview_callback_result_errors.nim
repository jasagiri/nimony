type Task = proc() {.closure.}

proc idle() = discard
proc wrap(f: Task): Task = f
proc second(f, g: Task): Task = g

proc relay(f: Task): Task =
  result = proc() {.closure.} = f()

proc main() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var active: Task = grow
  let original = wrap(active)
  active = idle
  let last = second(idle, grow)
  let indirect = relay(grow)
  let view = toOpenArray(data)
  original()
  last()
  indirect()
  discard view.len

main()
