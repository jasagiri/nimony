# Delaying a call cannot extend the lifetime of its caller's storage.
proc read(v: openArray[int32]) {.passive.} =
  discard v.len

proc submit() =
  var items = @[10'i32, 20'i32]
  let v = items.toOpenArray()
  discard delay read(v)
