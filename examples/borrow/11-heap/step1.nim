## Copy the frame into a shared display
## A desk and a remote control the same screen. Giving it a private copy
## lets the renderer reuse a buffer at once, at the cost of copying every pixel.
##
## 操作卓とリモコンで同じ画面を切り替える。
## 表示用に画像を複製すれば、描画側はすぐにバッファを再利用できる。
## しかし、画面を切り替えるたび全画素のコピーが必要になる。

import std/syncio

type
  Screen = ref object
    pixels: seq[int]
  Controls = object
    desk, remote: Screen

proc copyFrame(frame: openArray[int]): seq[int] =
  result = @[]
  for pixel in frame:
    result.add pixel

proc switchFrame(fromDesk: bool) =
  var previous = @[10, 20]
  var current = @[70, 80]
  let screen = Screen(pixels: copyFrame(previous))
  let controls = Controls(desk: screen, remote: screen)
  echo "before ", controls.desk.pixels[0]
  let selected = if fromDesk: controls.desk else: controls.remote
  selected.pixels = copyFrame(current)

  previous[0] = 0
  current[0] = 0
  echo "desk ", controls.desk.pixels[0], " remote ", controls.remote.pixels[0]
  echo "recycled ", previous[0]

switchFrame(false)
