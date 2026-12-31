## Keep the readings on loan while a worker pauses
## One worker can finish an urgent check while the daily count is paused.
## Appending could move the remaining samples before the worker resumes.
## Finish the count and let its handle leave scope before adding a reading.
##
## 観測値をコピーせずに貸し、日次集計を一時停止して同じワーカーで緊急確認を済ませる。
## 停止中に追記して格納先が変わると、再開後に残りの値を読めなくなる。
## 集計を完了させ、ハンドルがスコープを抜けてから次の観測値を追加する。

import std/[assertions, borrowtasks, syncio]

func countHot(samples: openArray[int]; total: int): int {.nimcall.} =
  result = total
  for sample in samples:
    if sample >= 30: inc result

proc report() {.raises.} =
  let pool = newBorrowPool(1)
  var readings = @[23, 30, 32, 27, 31, 29]
  block:
    var daily = submitBorrowed(readings.toOpenArray(), pool, 0, countHot, 2)
    let checkpoint = daily.waitBorrowed()
    doAssert checkpoint.phase == taskPaused and checkpoint.processed == 2
    when defined(borrowConflict):
      readings.add 34  # rejected
    var urgent = submitOwned(@[26, 35], pool, 0, countHot, 2)
    echo "urgent ", urgent.finishBorrowed().value
    echo "daily ", daily.finishBorrowed().value

  readings.add 34
  echo "stored ", readings.len
  pool.shutdown()

try:
  report()
except:
  quit "could not run the temperature report"
