## Edit pending orders during the packed count
## Validate both ranges together at runtime. Only the pending part can
## change while the worker counts. A conflicting split returns no usable
## parts. Editing the packed part is rejected at compile time.
##
## 出荷済みと未出荷の区間をまとめて実行時に検証する。区間が重なると
## 処理に進まない。分割できれば集計中に未出荷の注文だけを変更できる。
## 出荷済みの数量を集計途中で変える操作はコンパイル時に拒否される。

{.feature: "lastViewRead".}
import std/[borrowregions, borrowtasks, syncio]

func sum(orders: openArray[int]; count: int): int {.nimcall.} =
  result = count
  for units in orders: result += units

proc dispatch(pool: BorrowPool; packedEnd, nextStart: int) {.raises.} =
  var queue = @[8, 5, 7, 4]
  var group = queue.tryBorrowDisjoint([(0, packedEnd), (nextStart, queue.len)])
  if group.status != regionsReady or group.parts[1].len == 0:
    echo "check the split"
    return
  var task = submitBorrowed(group.parts[0].readView(), pool, 0, sum, 1)
  discard task.waitBorrowed()
  group.parts[1][0] = group.parts[1][0] + 2
  when defined(borrowConflict):
    group.parts[0][0] = group.parts[0][0] + 2  # rejected
  echo "packed ", task.finishBorrowed().value
  echo "next ", group.parts[1][0]

try:
  let pool = newBorrowPool(1)
  dispatch(pool, 2, 2)
  dispatch(pool, 3, 2)
  pool.shutdown()
except:
  quit "could not total the orders"
