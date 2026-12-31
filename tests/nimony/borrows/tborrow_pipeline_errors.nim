{.feature: "lastViewRead".}
import std/[borrowed, borrowregions, syncio]

proc otherHolder =
  var s = @[10, 20]
  let item = s.borrowAt(0)
  let input = s.toOpenArray()
  echo input[1]
  s.add 30
  echo item.get

proc futureRead =
  var s = @[10, 20]
  let input = s.toOpenArray()
  var halves = s.splitAtMut(1)
  halves.left[0] = 42
  echo input[0]

otherHolder()
futureRead()
