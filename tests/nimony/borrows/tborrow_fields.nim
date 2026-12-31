{.feature: "borrowedFields".}
import std/syncio

type
  Reader[T] = object
    item: lent T
  Sample = object
    value: int

proc `=destroy`(x: Sample) = discard
proc `=wasMoved`(x: var Sample) = x.value = 0
proc `=copy`(d: var Sample; s: Sample) {.error.}
proc `=dup`(s: Sample): Sample {.error.}

proc observe[T](x: var T): Reader[T] {.noinline.} =
  Reader[T](item: x)

proc run =
  var a = Sample(value: 42)
  var b = Sample(value: 21)
  block:
    var first = observe(a)
    block:
      let other = first
      echo other.item.value
    first = Reader[Sample](item: b)
    a.value = 3
    echo first.item.value, " ", a.value
  b.value = 4
  let immutable = 25
  let one = Reader[int](item: immutable)
  echo one.item
  var nums = @[10, 20, 30]
  var fixed = [5, 7]
  block:
    let view = Reader[int](item: nums[1])
    let elem = Reader[int](item: fixed[0])
    fixed[1] = 8
    echo view.item, " ", elem.item, " ", fixed[1]
  nums.add 40
  echo nums.len

run()
