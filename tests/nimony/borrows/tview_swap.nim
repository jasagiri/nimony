import std/assertions

type Reader = object
  data: openArray[int]

proc main() =
  var a = @[1]
  var b = @[2]
  var x = Reader(data: toOpenArray(a))
  block:
    var y = Reader(data: toOpenArray(b))
    swap(x, y)
    assert y.data[0] == 1
  a.add 3
  assert x.data[0] == 2
  assert addr(x.data[0]) == addr(b[0])

proc fields() =
  var a = @[1]
  var b = @[2]
  var v = [@[toOpenArray(a)], @[toOpenArray(b)]]
  swap(v[0], v[1])
  v[1] = @[]
  a.add 3
  assert v[0][0][0] == 2

main()
fields()

proc callbacks() =
  type Task = proc() {.closure.}
  var data = @[1]
  proc grow() {.closure.} = data.add 2
  var first: Task = grow
  var second: Task = proc() = discard
  let exchange = swap[Task]
  exchange(first, second)
  second()
  assert data.len == 2

callbacks()
