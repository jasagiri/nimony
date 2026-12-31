import std / [syncio, os]
type Rate = proc (samples: openArray[int]): int {.nimcall, noSideEffect.}
func total(samples: openArray[int]): int {.nimcall.} =
  result = 0
  for s in samples: result += s * 10
var rate: Rate = total
var n = 0
proc step() {.noinline.} =
  {.cast(assumeSync).}:
    n += 1
    let samples = @[1, 2, 3]
    echo "v2 ", rate(samples.toOpenArray(1, 2)), " ", n
  flushFile stdout
while true:
  step()
  sleep 5
