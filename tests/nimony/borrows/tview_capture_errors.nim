type Reader = proc(): int {.closure.}

proc local(): Reader =
  let a = @[1]
  let v = toOpenArray(a)
  result = proc(): int {.closure.} = v[0]

proc indirect(a: openArray[int]): Reader =
  proc first(): int {.closure.} = a[0]
  proc next(): int {.closure.} = first()
  let f = next
  result = f

proc store(): int =
  proc zero(): int = 0
  var f: Reader = zero
  block:
    let a = @[1]
    let views = @[toOpenArray(a)]
    f = proc(): int {.closure.} = views[0][0]
  result = f()

discard local()
discard indirect([1])
discard store()
