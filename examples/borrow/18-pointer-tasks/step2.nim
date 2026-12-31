## Record the next clip while a worker reads the first
## The paused worker still needs the first recording. The recorder can
## switch to a different clip. A write through the old pointer could move
## the samples before the worker resumes.
##
## 集計を一時停止しても、まだ読むフレームがある。録音先のポインタを
## 次の録音に向ければ追記できる。古いポインタから追記すると、
## 再開前に残りのフレームの格納先が移るおそれがある。

import std/[assertions, borrowtasks, syncio]

func quiet(frames: openArray[int]; count: int): int {.nimcall.} =
  result = count
  for level in frames:
    if level < 3: inc result

proc record() {.raises.} =
  let pool = newBorrowPool(1)
  var clip = @[9, 0, 8, 1]
  var next: seq[int] = @[]
  var recorder = addr clip
  let original = recorder
  block:
    var job = submitBorrowed(recorder[].toOpenArray(), pool, 0, quiet, 2)
    doAssert job.waitBorrowed().phase == taskPaused
    recorder = addr next
    recorder[].add 7
    when defined(borrowConflict):
      original[].add 7  # rejected
    echo "quiet frames ", job.finishBorrowed().value
  original[].setLen 0
  echo "next frames ", next.len
  pool.shutdown()

try:
  record()
except:
  quit "could not count the frames"
