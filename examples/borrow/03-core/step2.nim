## Keep just the selected column
## Replacing channel zero releases its old samples. The display keeps
## only the selected samples, so the timestamps can grow too. Either
## live channel could be on screen, so its samples must stay in place.
##
## 表示する測定値のビューだけを残すと、差し替え前の配列と時刻の列には
## 追記できる。どちらの測定値を表示するかは実行時に決まるので、
## 候補の配列を伸ばして表示中のデータを移動させる操作は拒否される。

import std/syncio

type Channel = object
  samples, times: openArray[int]

proc display(index: int) =
  var faulty = @[0, 0]
  var repaired = @[11, 12]
  var other = @[21, 22]
  var times = @[100, 200]
  let selected = block:
    var channels = [Channel(samples: faulty, times: times),
                    Channel(samples: other, times: times)]
    channels[0].samples = repaired
    channels[index].samples
  faulty.add 1
  times.add 300
  when defined(borrowConflict):
    repaired.add 13  # rejected
  echo "channel ", index, " last ", selected[1], " ticks ", times.len

display(0)
display(1)
