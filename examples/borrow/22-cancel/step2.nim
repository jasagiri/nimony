## Cancel a search and get the album back
## The worker reads the album itself. Cancelling stops the search, but the
## album stays lent until the handle of the job is gone.
##
## 検索はアルバムそのものを読む。取り消すと検索は止まるが、
## アルバムを変更できるのは、タスクの取っ手が無くなってからだ。

import std/[assertions, borrowtasks, syncio]

func sharp(photos: openArray[int]; count: int): int {.nimcall.} =
  result = count
  for focus in photos:
    if focus >= 50: inc result

proc search() {.raises.} =
  let pool = newBorrowPool(1)
  var album = @[80, 20, 90, 60, 10, 70]
  block:
    var job = submitBorrowed(album.toOpenArray(), pool, 0, sharp, 2)
    discard job.waitBorrowed()
    doAssert job.cancelBorrowed()
    when defined(borrowConflict):
      album.add 55  # rejected
    let found = job.finishBorrowed()
    echo "looked at ", found.processed, ", sharp ", found.value
  album.add 55
  echo "album ", album.len
  pool.shutdown()

try:
  search()
except:
  quit "could not search the album"
