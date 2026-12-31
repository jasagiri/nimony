## Copy the calibration offsets
## A recorder puts one offset per channel before the interleaved readings.
## A separate copy keeps the offsets intact while we correct the readings in place.
##
## 記録装置は各チャンネルの補正値を先頭に置き、続けて測定値を交互に並べる。
## 補正値を別の配列へコピーしておけば、測定値を書き換える間も読み続けられる。

import std/syncio

proc calibrate(lastOffset: int) =
  if lastOffset >= 0 and lastOffset < 5:
    var record = [1, 2, 11, 22, 13, 24]
    var offsets: seq[int] = @[]
    for i in 0 .. lastOffset: offsets.add record[i]
    let readings = record.toMutOpenArray(lastOffset + 1, 5)
    for i in 0 ..< readings.len:
      readings[i] = readings[i] - offsets[i mod offsets.len]
    stdout.write "corrected"
    for i in 0 ..< readings.len:
      stdout.write ' '
      stdout.write readings[i]
    stdout.write '\n'

calibrate(1) # Two channels
calibrate(0) # One channel
