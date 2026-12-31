import std/[borrowtasks, assertions]

func total(s: openArray[int]): int {.nimcall.} =
  result = 0
  for item in s: result += item

func keep(): bool {.nimcall, raises.} = false
func stop(): bool {.nimcall, raises.} = true

func fail(): bool {.nimcall, raises.} =
  raise IOError

proc joined() {.raises.} =
  var data = @[1, 2, 3]
  let r = runBorrowed(data.toOpenArray(), total, keep)
  doAssert not r.cancelled and r.value == 6
  data.add 4
  for i in 0 ..< 32:
    let x = runBorrowed(data.toOpenArray(), total, stop)
    if x.cancelled: doAssert x.value == 0
    else: doAssert x.value == 10
  data.add 5
  doAssert data.len == 5
  var caught = false
  try:
    discard runBorrowed(data.toOpenArray(), total, fail)
  except:
    caught = true
  doAssert caught
  data.add 6
  let final = runBorrowed(data.toOpenArray(), total, keep)
  doAssert final.value == 21

try:
  joined()
except:
  doAssert false
