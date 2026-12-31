# The first read ends before the split. Each subsequent phase uses the
# same sequence through a different holder without duplicating the sequence.
{.feature: "lastViewRead".}
import std/[assertions, borrowed, borrowregions, syncio, windowtables]

proc run =
  var samples = @[10, 20, 30, 40]
  let input = samples.toOpenArray()
  let first = input[0]
  block:
    var halves = samples.splitAtMut(2)
    block:
      var tail = halves.left.reborrow(1, 2)
      tail[0] = first + 1
      halves.right[0] = 31
    halves.left[0] = 9
  block:
    var windows = initWindowTable[string, int](samples)
    doAssert windows.put("center", 1, 3)
    let focus = windows.getWindow("center")
    let item = focus.borrowAt(1)
    echo focus[0], " ", item.get
  samples.add 50
  echo samples.len, " ", samples[0]

run()
