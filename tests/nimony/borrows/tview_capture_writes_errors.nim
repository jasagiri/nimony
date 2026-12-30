proc direct =
  var a = @[1]
  proc grow() {.closure.} = a.add 2
  let v = toOpenArray(a)
  grow()
  discard v.len

proc indirect =
  var data = (a: @[1], b: @[2])
  proc reset() {.closure.} = data.a = @[]
  proc update() {.closure.} = reset()
  let v = toOpenArray(data.a)
  update()
  discard v.len

proc consume(x: sink seq[int]) = discard

proc sinkArg =
  var a = @[1]
  let v = toOpenArray(a)
  proc take() {.closure.} = consume(a)
  take()
  discard v.len

direct()
indirect()
sinkArg()
