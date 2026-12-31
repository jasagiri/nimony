## Sell tickets directly from the ledger
## The counter borrows the seat count exclusively. A receipt borrows it for reading.
## The next sale must wait until printing ends or it would change the first receipt.
##
## 窓口は台帳の残席数を排他的に借りて更新し、発券中だけ読み取り用に貸し出す。
## 次の販売で今回の券に印字する残席数が変わらないよう、印字が済むまで更新を禁じる。

{.feature: "borrowedFields".}
import std/syncio

type
  Counter = object
    seats: var int
  Receipt = object
    sold: int
    remaining: lent int

proc sell() =
  var available = 12
  block:
    let counter = Counter(seats: available)
    counter.seats -= 3
    block:
      let receipt = Receipt(sold: 3, remaining: counter.seats)
      when defined(borrowConflict):
        dec counter.seats  # rejected
      echo "sold ", receipt.sold, ", seats left ", receipt.remaining
    dec counter.seats
  echo "after next sale ", available

sell()
