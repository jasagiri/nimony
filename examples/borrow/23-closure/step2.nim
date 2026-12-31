## Let a callback borrow the round
## The callback captures a view. As long as the callback exists, the points
## stay as they are. When it is gone the next entry can follow.
##
## コールバックは view を捕まえる。コールバックがある間、得点の配列は
## 変えられない。コールバックが無くなれば、次の得点を書き足せる。

import std/syncio

proc round() =
  var points = @[3, 1]
  block:
    let view = points.toOpenArray()
    let score = proc(team: int): int {.closure.} = view[team]
    when defined(borrowConflict):
      points.add 2  # rejected
    echo "home ", score(0), ", guests ", score(1)
  points.add 2
  echo "entries ", points.len

round()
