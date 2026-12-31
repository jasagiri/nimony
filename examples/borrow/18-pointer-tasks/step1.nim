## Duplicate a recording for a background count
## Copying the recording into an owned job lets the recorder move on
## immediately. Every frame must be copied before the worker can start.
##
## 録音を複製して集計タスクに渡せば、録音側は次の作業に移れる。
## ただし、集計を始める前に全フレームのコピーが必要になる。

import std/[borrowtasks, syncio]

func quiet(frames: openArray[int]; count: int): int {.nimcall.} =
  result = count
  for level in frames:
    if level < 3: inc result

proc record() {.raises.} =
  let pool = newBorrowPool(1)
  var clip = @[9, 0, 8, 1]
  var next: seq[int] = @[]
  var copy: seq[int] = @[]
  for level in clip: copy.add level
  block:
    var job = submitOwned(move(copy), pool, 0, quiet, 2)
    next.add 7
    echo "quiet frames ", job.finishBorrowed().value
  echo "next frames ", next.len
  pool.shutdown()

try:
  record()
except:
  quit "could not count the frames"
