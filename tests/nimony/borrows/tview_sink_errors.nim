type Holder = object
  data: openArray[int]

func later(i: int; v: sink openArray[int]): openArray[int] = v
func field(i: int; h: sink Holder): openArray[int] = h.data

proc use =
  var a = @[1]
  discard later(0, toOpenArray(a))
  discard field(0, Holder(data: toOpenArray(a)))

use()

type Owned = object
  data: array[2, int]

proc take(s: sink string): openArray[char] =
  let chars = toOpenArray(s)
  result = chars

proc takeField(o: sink Owned): openArray[int] = toOpenArray(o.data)

discard take("abc")
discard takeField(Owned(data: [1, 2]))

proc replace(h: var Holder; x: sink openArray[int]) =
  h.data = x

proc putLocal(p: var ptr UncheckedArray[openArray[int]]) =
  var a = @[1]
  p[0] = toOpenArray(a)
