import std / [borrowtasks, syncio, os]
var n = 0
func count(samples: openArray[int]; total: int): int {.nimcall.} =
  result = total
  for s in samples: result += s * 10
proc turn(pool: BorrowPool) {.raises, noinline.} =
  var readings = @[1, 1, 1, 1, 1, 1]
  block:
    var job = submitBorrowed(readings.toOpenArray(), pool, 0, count, 2)
    let half = job.waitBorrowed()
    sleep 100
    let all = job.finishBorrowed().value
    {.cast(assumeSync).}:
      n += 1
      echo "v2 ", half.processed, " ", all, " ", n
  readings.add 1
  flushFile stdout
proc main() {.raises.} =
  let pool = newBorrowPool(2)
  while true: turn(pool)
try: main()
except: quit 9
