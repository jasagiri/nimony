## Name passages without copying them
## The table holds only names and positions. It borrows the recording once,
## and every passage it hands out is a view into it. The recording can grow
## again when the table is gone.
##
## 表が持つのは名前と位置だけで、録音の配列は一度だけ借りる。
## 取り出した区間は元の配列を指す view になる。
## 表が無くなれば、また録音を続けられる。

import std/[syncio, windowtables]

proc play() =
  var levels = @[3, 5, 8, 2, 9]
  block:
    var passages = initWindowTable[string, int](levels)
    if not passages.put("intro", 0, 2) or not passages.put("solo", 2, 5):
      echo "no such passage"
    when defined(borrowConflict):
      levels.add 4  # rejected
    let solo = passages.getWindow("solo")
    echo "solo ", solo.len, " levels, starts at ", solo[0]
  levels.add 4
  echo "recorded ", levels.len

play()
