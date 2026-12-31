## Work on two copies of the seat plan
## Two clerks renumber the front and back rows of the same coach. With
## private row lists, the dispatcher must copy both results back by hand.
##
## 二人の担当者が同じ車両の前列と後列に座席番号を振る。
## 列ごとに配列を複製すれば独立に作業できるが、最後に両方を書き戻す必要がある。

import std/syncio

proc renumber() =
  var plan = @[1, 2, 1, 2]
  var waiting = @[99]
  var front = [plan[0], plan[1]]
  var back = [plan[2], plan[3]]
  for i in 0 .. 1:
    front[i] += 10
    back[i] += 20
    plan[i] = front[i]
    plan[i + 2] = back[i]
  echo "front ", plan[0], " ", plan[1]
  echo "back ", plan[2], " ", plan[3]
  echo "waiting ", waiting[0]

renumber()
