## Freeze the readings for a temperature report
## Count readings at or above 30 degrees after an urgent check elsewhere.
## A snapshot lets new readings arrive immediately but duplicates every
## sample taken before the cutoff.
##
## 30度以上の観測回数を集計する前に、別地点の緊急確認が入る。
## 締め切り時点の観測値をコピーすれば、次の観測値をすぐに追記できる。
## その代わり、集計が終わるまで全件の複製を置いておく必要がある。

import std/syncio

func countHot(samples: openArray[int]; total: int): int {.nimcall.} =
  result = total
  for sample in samples:
    if sample >= 30: inc result

proc report() =
  var readings = @[23, 30, 32, 27, 31, 29]
  var snapshot: seq[int] = @[]
  for reading in readings:
    snapshot.add reading

  readings.add 34
  echo "urgent ", countHot([26, 35], 0)
  echo "daily ", countHot(snapshot, 0)
  echo "stored ", readings.len

report()
