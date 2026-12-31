import std/assertions

# Each holder fits in the normal pass-by-value limit. Its views and
# the storage that contains them have different lifetimes.
type Small = object
  view: openArray[int]
  data: array[1, int]

func field(x: Small): openArray[int] {.noinline.} = toOpenArray(x.data)
func number(x: Small): lent int {.noinline.} = x.data[0]
func outer(x: array[1, Small]): openArray[Small] {.noinline.} = toOpenArray(x)
func item(x: (openArray[int], array[1, int])): openArray[int] {.noinline.} = toOpenArray(x[1])

func wrap(x: openArray[int]): Small = Small(view: x, data: [4])
func pass(x: openArray[int]): openArray[int] = wrap(x).view
func slice(x: openArray[int]): openArray[int] = toOpenArray(wrap(x).view, 0, 0)

proc main =
  let a = [1]
  let h = Small(view: toOpenArray(a), data: [2])
  let v = [h]
  let t = (toOpenArray(a), [3])
  let indirect: proc (x: Small): openArray[int] {.nimcall.} = field
  assert addr(field(h)[0]) == addr(h.data[0])
  assert addr(indirect(h)[0]) == addr(h.data[0])
  assert addr(number(h)) == addr(h.data[0])
  assert addr(outer(v)[0]) == addr(v[0])
  assert addr(item(t)[0]) == addr(t[1][0])
  let local = field(wrap(a))
  assert local[0] == 4
  assert pass(a)[0] == 1
  assert slice(a)[0] == 1

main()
