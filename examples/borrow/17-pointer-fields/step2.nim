## Lend just the lap time to the display
## A fixed pointer and its copy both lead to the stopwatch. A lent field
## lets the official prepare the next runner but prevents resetting the
## lap time before the display has read it.
##
## 時計を指す固定のポインタを複製しても、表示器が借りるのはラップタイムだけだ。
## 次の走者の番号は先に更新できる。読み上げる前にラップタイムを
## 書き換えると表示内容まで変わるため、その更新は拒否される。

{.feature: "borrowedFields".}
import std/syncio

type
  Watch = object
    lap, runner: int
  Card = object
    time: lent int

proc announce() =
  var watch = Watch(lap: 42, runner: 7)
  block:
    let timer = addr watch
    let display = timer
    let card = Card(time: display.lap)
    inc watch.runner
    when defined(borrowConflict):
      watch.lap = 0  # rejected
    echo "lap ", card.time
    echo "runner ", watch.runner
  watch.lap = 43
  echo "next lap ", watch.lap

announce()
