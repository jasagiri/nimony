## Reconcile the ticket counter by hand
## The cashier works on a copy of the remaining seat count.
## Forgetting to write it back would put the sold seats on sale again.
##
## 窓口は残席数をコピーして販売と発券を行い、最後に台帳へ書き戻す。
## 書き戻しを忘れると、売れた席をもう一度販売してしまう。

import std/syncio

type
  Counter = object
    seats: int
  Receipt = object
    sold, remaining: int

proc sell() =
  var available = 12
  block:
    var counter = Counter(seats: available)
    counter.seats -= 3
    block:
      let receipt = Receipt(sold: 3, remaining: counter.seats)
      echo "sold ", receipt.sold, ", seats left ", receipt.remaining
    dec counter.seats
    available = counter.seats
  echo "after next sale ", available

sell()
