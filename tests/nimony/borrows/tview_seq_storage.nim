import std/assertions

type Windows = seq[openArray[int]]

func parts(a: array[1, int]): Windows {.noinline.} =
  result = @[toOpenArray(a)]

proc main =
  let a = [7]
  let xs = parts(a)
  assert addr(xs[0][0]) == addr(a[0])
  let indirect: proc (a: array[1, int]): Windows {.nimcall.} = parts
  let ys = indirect(a)
  assert addr(ys[0][0]) == addr(a[0])
  let zs = parts([9])
  assert zs[0][0] == 9
  var n = 1
  let repeated = newSeqOf(n, toOpenArray(a))
  n = 2  # a length is not backing storage
  assert repeated.len == 1
  assert repeated[0][0] == 7

main()
