# A suspend does not end the borrow of frame-owned storage.
proc held() {.passive.} =
  var items = @[10, 20]
  let v = items.toOpenArray()
  let restart = delay()
  suspend()
  items.add 30
  discard v[0]
