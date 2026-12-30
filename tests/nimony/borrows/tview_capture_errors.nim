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

proc fromLocal =
  let a = @[1]
  let v = toOpenArray(a)
  proc hidden(): openArray[int] {.closure.} = v
  discard hidden().len

proc fromParam(v: openArray[int]) =
  iterator hidden(): openArray[int] {.closure.} = yield v
  for part in hidden(): discard part.len

fromLocal()
fromParam([2])

proc leaveBorrow =
  var v: openArray[int] = []
  var saved: seq[openArray[int]] = @[]
  proc store(x: openArray[int]) {.closure.} =
    v = x
    saved.add x
  var a = @[1]
  store(a)
  a.add 2
  discard v.len + saved.len

leaveBorrow()

proc delayedUpdate(x: var int): Reader =
  result = proc(): int {.closure.} =
    x = 2
    result = 0

proc delayedRead(x: out int): Reader =
  x = 1
  result = proc(): int {.closure.} = x

proc delayedArgs(x: varargs[int]): Reader =
  result = proc(): int {.closure.} = x[0]

var n = 1
discard delayedUpdate(n)
discard delayedRead(n)
discard delayedArgs(1)
