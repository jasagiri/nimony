## Append as soon as the last lap has been read
## Reading the three times and the length leaves just an integer. The log
## can grow now. Moving the append before the calculation could invalidate
## the view before the last read.
##
## 三区間の時間と件数から平均を計算した後、残るのは整数値だけだ。
## 最終読み取りを判定できるので、その場で追記できる。
## 計算前の追記は、まだ読む区間の格納先を変えかねない。

{.feature: "lastViewRead".}
import std/syncio

proc finish() =
  var times = @[5, 7, 6]
  let laps = times.toOpenArray()
  when defined(borrowConflict):
    times.add 0  # rejected
  let first = laps[0]
  let second = laps[1]
  let third = laps[2]
  let average = (first + second + third) div laps.len
  times.add average
  echo "pace ", times[3]
  echo "entries ", times.len

finish()
