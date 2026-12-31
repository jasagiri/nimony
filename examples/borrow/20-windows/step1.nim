## Copy each passage of a recording
## A player jumps to a passage by its name. Keeping every passage as a list of
## its own lets the recording go on, but stores all the levels twice.
##
## 録音の区間に名前を付けて、名前で呼び出す。区間ごとに別の配列へ写せば
## 録音は続けられるが、同じ音量の値を二重に持つことになる。

import std/[syncio, tables]

proc play() =
  var levels = @[3, 5, 8, 2, 9]
  var passages = initTable[string, seq[int]]()
  passages["intro"] = @[levels[0], levels[1]]
  passages["solo"] = @[levels[2], levels[3], levels[4]]
  levels.add 4
  let solo = passages.getOrQuit("solo")
  echo "solo ", solo.len, " levels, starts at ", solo[0]
  echo "recorded ", levels.len

play()
