## Copy one sensor channel for the display
## Replace a faulty reading, then select a channel at runtime. A separate
## display buffer lets recording resume but duplicates the selected samples.
##
## 故障したセンサーの測定値を差し替え、表示する列を実行時に選ぶ。
## 表示用の配列を用意すれば記録を再開できるが、選んだ列を複製する手間がかかる。

import std/syncio

type Channel = object
  samples, times: openArray[int]

proc display(index: int) =
  var faulty = @[0, 0]
  var repaired = @[11, 12]
  var other = @[21, 22]
  var times = @[100, 200]
  var selected: seq[int] = @[]
  block:
    var channels = [Channel(samples: faulty, times: times),
                    Channel(samples: other, times: times)]
    channels[0].samples = repaired
    for sample in channels[index].samples:
      selected.add sample
  faulty.add 1
  times.add 300
  echo "channel ", index, " last ", selected[1], " ticks ", times.len

display(0)
display(1)
