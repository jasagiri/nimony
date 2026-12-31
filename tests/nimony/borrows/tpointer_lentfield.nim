{.feature: "borrowedFields".}
import std/syncio

type
  Reader = object
    value: lent int
  Pair = object
    left, right: int

proc run() =
  var pair = Pair(left: 1, right: 2)
  block:
    let p = addr pair
    let alias = p
    let r = Reader(value: alias.left)
    pair.right = 3
    echo r.value, " ", pair.right
  pair.left = 4
  echo pair.left

run()
