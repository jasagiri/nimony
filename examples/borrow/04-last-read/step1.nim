## Leave the block before adding the average
## A runner keeps lap times and a summary in one log. A separate block
## ends the view's lifetime, so the average has to cross the block boundary.
##
## 走者のラップタイムと平均を同じ記録に残す。区間を読み終える位置を
## ブロックの終わりで示すため、計算した平均だけを外に持ち出す。

import std/syncio

proc finish() =
  var times = @[5, 7, 6]
  var average = 0
  block:
    let laps = times.toOpenArray()
    average = (laps[0] + laps[1] + laps[2]) div laps.len
  times.add average
  echo "pace ", times[3]
  echo "entries ", times.len

finish()
