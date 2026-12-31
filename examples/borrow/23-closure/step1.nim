## Let a callback keep its own copy
## A scoreboard looks up points through a callback. The callback owns a copy of
## the round, so it also works while the next round is being entered.
##
## 得点板は、コールバックを通して得点を引く。コールバックが結果の複製を
## 持っていれば、次の回を入力している間も答えられる。

import std/syncio

proc round() =
  var points = @[3, 1]
  var copy: seq[int] = @[]
  for p in points: copy.add p
  let score = proc(team: int): int {.closure.} = copy[team]
  points.add 2
  echo "home ", score(0), ", guests ", score(1)
  echo "entries ", points.len

round()
