type Reader = ref object
  data: openArray[int]

proc consume(x: Reader) {.passive.} = discard x.data.len
proc store(x: sink Reader) {.passive.} = discard x.data.len

proc driver() {.passive.} =
  var a = @[1, 2]
  let r = Reader(data: toOpenArray(a))
  let f = consume
  discard delay(consume(r))
  discard delay(f(r))
  discard delay(store(r))

driver()
