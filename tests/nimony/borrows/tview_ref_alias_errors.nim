type
  Reader = ref object
    data: openArray[int]
    saved: seq[openArray[int]]
  Owner = object
    reader: Reader

proc store(target: Reader) {.used.} =
  var a = [1, 2]
  let alias = target
  alias.data = toOpenArray(a)

proc storeNested(owner: Owner) {.used.} =
  var xs = @[3, 4]
  let reader = owner.reader
  let alias = reader
  alias.saved.add toOpenArray(xs)

proc storeParam(target: Reader; input: openArray[int]) {.used.} =
  let alias = target
  alias.data = input
