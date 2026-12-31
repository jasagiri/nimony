# A directly called iterator may borrow from its caller. Both natural
# exhaustion and early cancellation unwind before the next mutation.
import std/syncio

iterator observe(input: openArray[int]): int {.closure.} =
  defer:
    {.cast(noSideEffect).}:
      echo "close"
  yield input[0]
  yield input[1]

proc run(stop: bool) =
  var data = @[1, 2]
  for item in observe(data):
    echo item
    if stop: break
  data.add 3
  echo data.len

run(false)
run(true)
