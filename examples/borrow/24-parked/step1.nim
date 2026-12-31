## Copy an order before waiting for the kitchen
## A waiter reads the first dish, waits, and reads the second one. A copy made
## before the wait stays valid however long the kitchen takes.
##
## 給仕は一品目を読み上げ、厨房を待ってから二品目を読む。待つ前に複製すれば、
## 待っている間に注文が増えても、読む内容は変わらない。

import std/syncio

type Order = ref object
  resume: Continuation

proc drive(c: Continuation) =
  var c = c
  while not c.stopping: c = advance(c)

proc serve(order: Order; dishes: sink seq[int]) {.passive.} =
  var items = dishes
  var copy: seq[int] = @[]
  for dish in items: copy.add dish
  echo "serve ", copy[0]
  order.resume = delay()
  suspend()
  items.add 30
  echo "serve ", copy[1]
  echo "dishes ", items.len

proc evening() =
  let order = Order()
  drive(delay serve(order, @[10, 20]))
  echo "kitchen"
  drive(order.resume)

evening()
