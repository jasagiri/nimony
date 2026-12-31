## Hand a search its own copy of the album
## Someone closes the search window halfway. The worker owns a copy, so the
## album is free at any time, but every photo was copied for half a search.
##
## 写真を検索している途中で画面が閉じられる。複製を渡しておけば、アルバムは
## いつでも変更できる。ただし、半分で終わる検索のために全件を写している。

import std/[assertions, borrowtasks, syncio]

func sharp(photos: openArray[int]; count: int): int {.nimcall.} =
  result = count
  for focus in photos:
    if focus >= 50: inc result

proc search() {.raises.} =
  let pool = newBorrowPool(1)
  var album = @[80, 20, 90, 60, 10, 70]
  var copy: seq[int] = @[]
  for focus in album: copy.add focus
  var job = submitOwned(move(copy), pool, 0, sharp, 2)
  discard job.waitBorrowed()
  doAssert job.cancelBorrowed()
  album.add 55
  let found = job.finishBorrowed()
  echo "looked at ", found.processed, ", sharp ", found.value
  echo "album ", album.len
  pool.shutdown()

try:
  search()
except:
  quit "could not search the album"
