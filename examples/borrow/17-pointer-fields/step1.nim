## Freeze the lap time on a score card
## A race official copies the time from the stopwatch. The copy keeps
## the display steady even if someone resets the watch before it is read.
##
## 計時係が時計の値を記録用紙に書き写す。
## 結果を読み上げる前に時計をリセットしても、控えた値は変わらない。

import std/syncio

type
  Watch = object
    lap, runner: int
  Card = object
    time: int

proc announce() =
  var watch = Watch(lap: 42, runner: 7)
  let card = Card(time: watch.lap)
  inc watch.runner
  echo "lap ", card.time
  echo "runner ", watch.runner
  watch.lap = 43
  echo "next lap ", watch.lap

announce()
