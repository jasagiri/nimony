## Keep a receipt by copying the order
## A checkout switches to the next order before it prints the first receipt.
## A private list keeps the prices stable but copies every line item.
##
## 会計を次の注文に切り替えてから、前の注文のレシートを発行する。
## 専用の配列に価格を控えれば値は変わらないが、全明細のコピーが必要だ。

import std/syncio

proc checkout() =
  var first = @[30, 15]
  var next: seq[int] = @[]
  var active = addr first
  var receipt: seq[int] = @[]
  for price in active[]: receipt.add price
  active = addr next
  active[].add 12
  echo "invoice ", receipt[0] + receipt[1]
  echo "next order ", next[0]

checkout()
