proc capture(x: var seq[int]) {.passive.} =
  let v = toOpenArray(x)
  proc first() {.passive, closure.} = discard v[0]
  proc length() {.passive, closure.} = discard x.len
  proc relay() {.passive, closure.} = length()
  let f = relay
  discard delay(first())
  discard delay(f())

var values = @[3]
capture(values)
