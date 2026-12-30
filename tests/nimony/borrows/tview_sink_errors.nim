type Holder = object
  data: openArray[int]

func later(i: int; v: sink openArray[int]): openArray[int] = v
func field(i: int; h: sink Holder): openArray[int] = h.data

proc use =
  var a = @[1]
  discard later(0, toOpenArray(a))
  discard field(0, Holder(data: toOpenArray(a)))

use()
