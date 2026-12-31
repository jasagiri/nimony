## Renumber both rows in place
## A pointer switches to the waiting list. Its first slice still belongs
## to the seat plan, just like the copy of the pointer. Starting the back
## row at seat 1 would give both clerks write access to that seat.
##
## 片方のポインタを待機列へ向けても、切り出した前列と別名は元の座席表を指す。
## 添字 0 と 1 を前列、2 と 3 を後列として直接更新できる。
## 後列を 1 から始めると同じ席に二つの番号を書き込むことになる。

{.feature: "lastViewRead".}
import std/syncio

proc renumber() =
  var plan = @[1, 2, 1, 2]
  var waiting = @[99]
  var desk = addr plan
  let coach = desk
  let front = desk[].toMutOpenArray(0, 1)
  desk = addr waiting
  when defined(borrowConflict):
    let back = coach[].toMutOpenArray(1, 3)  # rejected
  else:
    let back = coach[].toMutOpenArray(2, 3)
  for i in 0 .. 1:
    front[i] += 10
    back[i] += 20
  echo "front ", plan[0], " ", plan[1]
  echo "back ", plan[2], " ", plan[3]
  echo "waiting ", desk[][0]

renumber()
