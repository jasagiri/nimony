## Close the reader before adding the subtotal
## A warehouse scanner stores counts in a crate log. A short block
## closes the reader before the scanner appends a subtotal to that log.
##
## 倉庫で読み取った箱ごとの個数を同じ記録に並べる。
## 読み取り用の区間をブロックに閉じ込めてから小計を末尾に追加する。

import std/syncio

proc scan() =
  var counts = @[2, 8, 3]
  let scanner = addr counts
  var total = 0
  block:
    let row = scanner[].toOpenArray()
    total = row[0] + row[1] + row[2]
  counts.add total
  echo "total ", counts[3]
  echo "lines ", counts.len

scan()
