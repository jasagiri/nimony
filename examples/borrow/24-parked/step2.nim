## Keep reading the same order after the wait
## The view lives in the frame of the waiting call, next to the order it reads.
## A wait does not end the loan: the order cannot grow before the last read.
##
## view は、待っている呼び出しのフレームに、注文と一緒に残る。
## 待っても貸し出しは終わらない。最後に読み終えるまで注文は増やせない。

import std/syncio

type Order = ref object
  resume: Continuation

proc drive(c: Continuation) =
  var c = c
  while not c.stopping: c = advance(c)

proc serve(order: Order; dishes: sink seq[int]) {.passive.} =
  var items = dishes
  block:
    let view = items.toOpenArray()
    echo "serve ", view[0]
    order.resume = delay()
    suspend()
    when defined(borrowConflict):
      items.add 30  # rejected
    echo "serve ", view[1]
  items.add 30
  echo "dishes ", items.len

proc evening() =
  let order = Order()
  drive(delay serve(order, @[10, 20]))
  echo "kitchen"
  drive(order.resume)

evening()
