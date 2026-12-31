import std/assertions

func empty(): openArray[int] = []

proc use(n: int) =
  let v = toOpenArray([n, n + 1])
  let chars = toOpenArray("abc")
  assert v[0] == n
  assert chars[1] == 'b'
  assert empty().len == 0

use(1)
