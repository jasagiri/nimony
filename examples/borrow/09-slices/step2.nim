## Calibrate in place with two slices
## The offsets keep their original end when the cursor advances to the readings.
## Skipping the increment would overwrite an offset needed for later readings.
##
## 先頭の補正値を読む区間は、カーソルを進めても作成時の終端を保つ。
## 両端を含む区間なので、一つ進め忘れると後で使う補正値まで書き換えてしまう。

{.feature: "lastViewRead".}
import std/syncio

proc calibrate(lastOffset: int) =
  if lastOffset >= 0 and lastOffset < 5:
    var record = [1, 2, 11, 22, 13, 24]
    var cursor = lastOffset
    let offsets = record.toOpenArray(0, cursor)
    when defined(borrowConflict):
      let readings = record.toMutOpenArray(cursor, 5)  # rejected
    else:
      inc cursor
      let readings = record.toMutOpenArray(cursor, 5)
    for i in 0 ..< readings.len:
      readings[i] = readings[i] - offsets[i mod offsets.len]
    stdout.write "corrected"
    for i in 0 ..< readings.len:
      stdout.write ' '
      stdout.write readings[i]
    stdout.write '\n'

calibrate(1) # Two channels
calibrate(0) # One channel
