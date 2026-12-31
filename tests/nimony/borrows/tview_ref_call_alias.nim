import std/assertions

type Reader = ref object
  data: openArray[int]

proc read(a: openArray[int]): Reader {.noinline.} =
  Reader(data: a)

proc itself(r: Reader): Reader {.noinline.} = r

proc main() =
  var a = @[1, 2]
  var b = @[3, 4]
  let original = read(toOpenArray(a))
  block:
    var saved = original
    block:
      let copy = original
      saved = itself(copy)
    assert saved.data[0] == 1
    let separate = read(toOpenArray(a))
    block:
      let alias = itself(separate)
      alias.data = toOpenArray(b)
    assert original.data[1] == 2
    assert separate.data[1] == 4
  b.add 5
  assert b[2] == 5

main()
