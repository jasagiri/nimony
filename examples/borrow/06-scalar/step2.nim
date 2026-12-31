## Borrow just the selected frame
## The preview stores a read-only handle. An invalid index gives an empty handle.
## Growing the list could move the pixels. Finish reading before appending.
##
## 選んだフレームを読み取り専用のハンドルで保持する。範囲外なら空のハンドルになる。
## 一覧への追加で画素の格納先が移る可能性があるため、プレビューを閉じてから追加する。

import std/[borrowed, syncio]

type
  Frame = object
    number: int
    pixels: array[4, int]
  Preview = object
    frame: Borrowed[Frame]

proc show(frames: var seq[Frame]; index: int) =
  let preview = Preview(frame: frames.borrowAt(index))
  if not preview.frame.hasValue:
    echo "missing index ", index
    return
  when defined(borrowConflict):
    frames.add Frame(number: 3, pixels: [9, 10, 11, 12])  # rejected
  echo "frame ", preview.frame.get.number, ", first pixel ", preview.frame.get.pixels[0]

proc run() =
  var frames = @[Frame(number: 1, pixels: [5, 6, 7, 8]),
                 Frame(number: 2, pixels: [42, 43, 44, 45])]
  show(frames, 1)
  show(frames, 2)
  frames.add Frame(number: 3, pixels: [9, 10, 11, 12])
  echo "frames ", frames.len

run()
