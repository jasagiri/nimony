## Write the subtotal through a second pointer
## The reader and writer name the same crate log. After the last count
## is read the writer can append immediately. Appending earlier might
## move the storage while the reader still needs it.
##
## 読み取り用と書き込み用のポインタは同じ記録を指す。最後の個数を
## 読んだ直後に、別名を使って小計を書き込める。先に追記すると
## 読み取り途中で格納先が移るおそれがある。

{.feature: "lastViewRead".}
import std/syncio

proc scan() =
  var counts = @[2, 8, 3]
  let scanner = addr counts
  let writer = scanner
  let row = scanner[].toOpenArray()
  when defined(borrowConflict):
    writer[].add 0  # rejected
  let first = row[0]
  let second = row[1]
  let third = row[2]
  let total = first + second + third
  writer[].add total
  echo "total ", counts[3]
  echo "lines ", counts.len

scan()
