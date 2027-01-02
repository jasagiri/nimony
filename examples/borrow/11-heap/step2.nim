## Recycle the frame that just left the screen
## Both controls lead to the same Screen. Switching through either one
## releases the previous frame. Clearing the current frame would erase
## a pixel still visible through both controls.
##
## 操作卓とリモコンは同じ画面を指す。どちらで切り替えても古い画像の借用は終わる。
## 画素をコピーせず、古いバッファだけを次の描画に使える。
## 表示中の画像まで消すと、どちらの操作経路でも画素が欠けてしまう。

import std/syncio

type
  Screen = ref object
    pixels: openArray[int]
  Controls = object
    desk, remote: Screen

proc switchFrame(fromDesk: bool) =
  var previous = @[10, 20]
  var current = @[70, 80]
  let screen = Screen(pixels: previous.toOpenArray())
  let controls = Controls(desk: screen, remote: screen)
  echo "before ", controls.desk.pixels[0]
  let selected = if fromDesk: controls.desk else: controls.remote
  selected.pixels = current.toOpenArray()

  previous[0] = 0
  when defined(borrowConflict):
    current[0] = 0  # rejected
  echo "desk ", controls.desk.pixels[0], " remote ", controls.remote.pixels[0]
  echo "recycled ", previous[0]

switchFrame(false)
