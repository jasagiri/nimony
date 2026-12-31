## Copy a frame for the preview
## The preview owns a snapshot, so it can outlive changes to the frame list.
## Displaying just the first pixel still copies the whole frame.
##
## プレビュー用に選んだフレームを丸ごとコピーする。
## 元の一覧を後で変更できるが、先頭の画素だけを見たい場合も全画素を複製する。

import std/syncio

type
  Frame = object
    number: int
    pixels: array[4, int]
  Preview = object
    frame: Frame

proc show(frames: seq[Frame]; index: int) =
  if index < 0 or index >= frames.len:
    echo "missing index ", index
    return
  let preview = Preview(frame: frames[index])
  echo "frame ", preview.frame.number, ", first pixel ", preview.frame.pixels[0]

proc run() =
  var frames = @[Frame(number: 1, pixels: [5, 6, 7, 8]),
                 Frame(number: 2, pixels: [42, 43, 44, 45])]
  show(frames, 1)
  show(frames, 2)
  frames.add Frame(number: 3, pixels: [9, 10, 11, 12])
  echo "frames ", frames.len

run()
