## Copy the attendance counts for one gate
## Each gate has two shifts. Copying the counts into a separate list lets
## the ticket office reuse the log while an iterator totals the shifts.
##
## 入口ごとに昼と夜の入場者数を記録する。集計する入口の二件を別の配列に移せば、
## 元の記録を更新できる。集計のたびに対象の件数だけ書き写すことになる。

import std/syncio

iterator shifts(counts: openArray[int]): int =
  for n in counts: yield n

proc closeGate() =
  var log = @[2, 6, 3, 4]
  var copy: seq[int] = @[]
  for i in 2 .. 3: copy.add log[i]
  log.add 5
  var total = 0
  for n in shifts(copy): total += n
  echo "gate B ", total
  echo "next ", log[4]

closeGate()
