import std/assertions

type Reader = ref object
  data: openArray[int]

proc fromArray(a: array[2, int]): Reader {.noinline.} =
  Reader(data: toOpenArray(a))

proc fromView(v: openArray[int]): Reader {.noinline.} =
  Reader(data: v)

proc main() =
  var a = [5, 7]
  var b = @[3, 9]
  block:
    let first = fromArray(a)
    let second = fromView(toOpenArray(b))
    assert first.data[0] == 5
    assert second.data[1] == 9
  a[0] = 8
  b.add 10
  assert a[0] + b[2] == 18

main()
