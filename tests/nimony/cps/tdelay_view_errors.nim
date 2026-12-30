proc read(x: openArray[int]) {.passive.} = discard x
proc save(x: sink seq[openArray[int]]) {.passive.} = discard x
proc many(x: varargs[int]) {.passive.} = discard x

proc driver() {.passive.} =
  var a = @[4]
  let f = read
  let c = delay(f(a))
  complete(c)
  let d = delay(save(@[toOpenArray(a)]))
  complete(d)
  let e = delay(many(a[0], a[0]))
  complete(e)

proc generic[T](x: openArray[T]) {.passive.} = discard x

proc spawn[T](x: seq[T]) {.passive.} =
  let c = delay(generic(x))
  complete(c)

driver()
spawn(@[1])
