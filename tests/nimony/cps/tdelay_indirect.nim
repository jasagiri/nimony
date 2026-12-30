import std/assertions

type
  Payload = object
    name: string
  Box = ref object
    item: Payload
  Task = proc (b: Box; x: seq[int]) {.passive, nimcall.}
  Jobs = object
    run: Task

var destroyed {.threadvar.}: int
var calls {.threadvar.}: int
var chosen {.threadvar.}: int

func `=wasMoved`(x: var Payload) {.nodestroy, inline.} = zeroMem(addr x, sizeof(x))
proc `=destroy`(x: Payload) {.sideEffect.} =
  if x.name.len != 0: inc destroyed

proc read(b: Box; x: seq[int]) {.passive.} =
  assert b.item.name == "box"
  assert x[1] == 5
  inc calls

proc choose(): Task =
  inc chosen
  result = read

proc main() =
  var c, d, e: Continuation
  block:
    let b = Box(item: Payload(name: "box"))
    let x = @[4, 5]
    let h = Jobs(run: read)
    let f = h.run
    c = delay(h.run(b, x))
    d = delay(f(b, x))
    e = delay(choose()(b, x))
  assert destroyed == 0
  assert chosen == 1
  assert calls == 0
  complete(c)
  complete(d)
  assert destroyed == 0
  complete(e)
  assert calls == 3
  assert chosen == 1
  assert destroyed == 1

main()

# The frame must also retain the callee's own environment.
type Callback = proc () {.passive, closure.}

proc make(n: int): Callback =
  result = proc () {.passive, closure.} =
    calls += n

proc schedule() =
  var c: Continuation
  block:
    let jobs: array[1, Callback] = [make(5)]
    c = delay(jobs[0]())
  assert calls == 3
  complete(c)
  assert calls == 8

schedule()

proc add(x: seq[int]) {.passive.} = calls += x[0]
proc sub(x: seq[int]) {.passive.} = calls -= x[0]

proc select(flag: bool) =
  var c: Continuation
  block:
    let x = @[3]
    c = delay((if flag: add else: sub)(x))
  complete(c)

select(true)
assert calls == 11
select(false)
assert calls == 8
