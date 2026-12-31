import std/[assertions, borrowtasks]

func sum[T: SomeInteger](s: openArray[T]; n: T): T {.nimcall.} =
  result = n
  for x in s: result += x

proc size(s: openArray[int]; n: int): int {.nimcall, noSideEffect.} = n + s.len

proc acceptOrdinary(f: proc (s: openArray[int]; n: int): int): int =
  f([1, 2].toOpenArray(), 0)

proc run() {.raises.} =
  let pool = newBorrowPool(1)
  let inferred = sum[int]
  let typed: BorrowReducer[int, int] = inferred
  var a = submitOwned(@[1, 2], pool, 1, typed, 1)
  var b = submitOwned(@[2, 3], pool, 0, size, 1)
  doAssert a.finishBorrowed().value == 4
  doAssert b.finishBorrowed().value == 2
  doAssert acceptOrdinary(inferred) == 3
  let callbacks: seq[proc (s: openArray[int]; n: int): int] = @[inferred, size]
  doAssert acceptOrdinary(callbacks[0]) == 3
  doAssert acceptOrdinary(callbacks[1]) == 2

try: run()
except: doAssert false
