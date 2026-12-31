## Total one gate directly from the log
## Index the two windows by gate name and pass the selected one directly
## to the iterator. Appending a shift mid-loop could move the log before
## the next count is read. Wait until the loop and its windows end.
##
## 列挙型で入口を選び、その区間をコピーせずにイテレータへ渡す。
## 集計の途中で追記すると、次の件数を読む前に格納先が移るおそれがある。
## ループと区間の利用が終わってから次の記録を追加する。

import std/syncio

type Gate = enum gateA, gateB

iterator shifts(counts: openArray[int]): int =
  for n in counts: yield n

proc closeGate() =
  var log = @[2, 6, 3, 4]
  var total = 0
  block:
    let gates: array[Gate, openArray[int]] = [
      log.toOpenArray(0, 1), log.toOpenArray(2, 3)]
    for n in shifts(gates[gateB]):
      when defined(borrowConflict):
        log.add 5  # rejected
      total += n
  log.add 5
  echo "gate B ", total
  echo "next ", log[4]

closeGate()
