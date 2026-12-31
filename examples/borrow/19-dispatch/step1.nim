## Isolate the packed orders before the next edit
## A packing team totals the completed part of a queue while a dispatcher
## adjusts the next order. Check the cut points and copy the packed part
## before handing it to a worker.
##
## 出荷済みの数量を集計しながら、担当者が次の注文を修正する。
## 境界を手作業で確認し、出荷済みの部分を別の配列に移してから集計を頼む。

import std/[borrowtasks, syncio]

func sum(orders: openArray[int]; count: int): int {.nimcall.} =
  result = count
  for units in orders: result += units

proc dispatch(pool: BorrowPool; packedEnd, nextStart: int) {.raises.} =
  var queue = @[8, 5, 7, 4]
  if packedEnd < 0 or packedEnd > nextStart or nextStart >= queue.len:
    echo "check the split"
    return
  var packed: seq[int] = @[]
  for i in 0 ..< packedEnd: packed.add queue[i]
  var task = submitOwned(move(packed), pool, 0, sum, 1)
  queue[nextStart] += 2
  echo "packed ", task.finishBorrowed().value
  echo "next ", queue[nextStart]

try:
  let pool = newBorrowPool(1)
  dispatch(pool, 2, 2)
  dispatch(pool, 3, 2)
  pool.shutdown()
except:
  quit "could not total the orders"
