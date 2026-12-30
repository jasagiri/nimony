import std/assertions

type Task = proc() {.closure.}

proc idle() = discard
proc wrap(f: Task): Task = f
proc second(f, g: Task): Task = g

proc main() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let safe = second(grow, idle)
  let actual = wrap(wrap(grow))
  block:
    let view = toOpenArray(data)
    safe()
    assert view[0] == 1
  actual()
  assert data.len == 2

main()
