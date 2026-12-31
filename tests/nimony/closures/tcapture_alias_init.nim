import std/assertions

type Record = object
  value: int

# Storing the address of a var parameter must not invoke the
# referent's move hook on the pointer slot in the closure environment.
var resets {.threadvar.}: int

proc `=wasMoved`(x: var Record) {.nodestroy.} =
  inc resets
  x.value = 0

proc visit(x: var Record) =
  proc read() {.closure.} = assert x.value == 3
  let f = read
  f()

proc main() =
  var x = Record(value: 3)
  resets = 0
  visit(x)
  assert resets == 0
  assert x.value == 3

main()
