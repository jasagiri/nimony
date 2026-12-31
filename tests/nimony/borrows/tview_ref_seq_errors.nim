type
  Reader = ref object
    views: seq[openArray[int]]
    groups: seq[seq[openArray[int]]]

proc save(r: Reader) {.used.} =
  var a = @[1, 2]
  r.views[0] = toOpenArray(a)

proc append(r: Reader) {.used.} =
  var a = [1, 2]
  r.views.add toOpenArray(a)

proc extend(r: Reader; data: openArray[int]) {.used.} =
  r.views.add data

proc appendNested(r: Reader) {.used.} =
  var items = @[4, 6]
  r.groups[0].add toOpenArray(items)
