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

type Hooks = object
  before, after: Task

proc pair(p, q: Task): Hooks = Hooks(before: p, after: q)
proc select(h: Hooks): Task = h.after

proc fields() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  let h = pair(grow, idle)
  let f = select(h)
  let view = toOpenArray(data)
  h.after()
  f()
  assert view[0] == 1

fields()

proc relay(f: Task): Task =
  result = proc() {.closure.} = f()

proc deferCall() =
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var later: Task = idle
  block:
    let view = toOpenArray(data)
    let first = wrap(grow)
    let h = pair(first, idle)
    select(h)()
    later = relay(first)
    assert view[0] == 1
  later()
  assert data.len == 2

deferCall()
