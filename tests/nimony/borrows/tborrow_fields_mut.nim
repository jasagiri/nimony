{.feature: "borrowedFields".}
import std/syncio

type Writer[T] = object
  item: var T

type Reader[T] = object
  item: lent T

proc addTwo(x: var int) =
  x = x + 2

proc run() =
  var a = 1
  var b = 3
  block:
    let x = Writer[int](item: a)
    let y = Writer[int](item: b)
    x.item = 5
    inc y.item
    addTwo x.item
    block:
      let observer = Reader[int](item: x.item)
      echo observer.item, " ", y.item
    inc x.item
  echo a, " ", b
  dec a
  if a > 1:
    let w = Writer[int](item: a)
    inc w.item
  while b < a:
    let w = Writer[int](item: b)
    inc w.item
  echo a, " ", b
  var flag = false
  block:
    let w = Writer[bool](item: flag)
    w.item = true
  if flag: echo "set"

run()
