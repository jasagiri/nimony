import std/[borrowtasks, syncio]

proc noisy(s: openArray[int32]; n: int32): int32 {.nimcall.} =
  echo n
  n + s[0]

func effect(s: openArray[int32]; n: int32): int32 {.nimcall, sideEffect.} =
  noisy(s, n)

type Plain = proc(s: openArray[int32]; n: int32): int32
proc change(slot: var Plain) = slot = noisy
func pure(s: openArray[int32]; n: int32): int32 = n + s[0]

proc reject() {.raises.} =
  let pool = newBorrowPool(1)
  var source = @[1'i32, 2'i32]
  let inferred = noisy
  discard submitBorrowed(source.toOpenArray(), pool, 0'i32, noisy, 1)
  discard submitOwned(@[1'i32], pool, 0'i32, inferred, 1)
  discard startBorrowed(source.toOpenArray(), 0'i32, effect, 1)
  let forged: BorrowReducer[int32, int32] = noisy
  discard forged(source.toOpenArray(), 0'i32)
  discard cast[BorrowReducer[int32, int32]](noisy)
  var slot: BorrowReducer[int32, int32] = pure
  change(slot)

try: reject()
except: discard
