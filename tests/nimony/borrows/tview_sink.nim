import std/assertions

# Passing the descriptor to a sink leaves its backing array at the caller.
func pass(v: sink openArray[int]): openArray[int] = v

proc consume =
  var a = @[1]
  var v = toOpenArray(a)
  let saved = pass(v)
  assert saved[0] == 1

consume()
