func readPart(s: openArray[int]): tuple[item: lent int] =
  result = (item: s[0])

proc writePart(s: MutOpenArray[int]): tuple[item: var int] =
  result = (item: s[0])

proc grow() {.used.} =
  var data = @[1, 2]
  let saved = readPart(data)
  data.add 3
  discard saved.item

proc growWritable() {.used.} =
  var data = @[1, 2]
  let saved = writePart(toMutOpenArray(data))
  data.add 3
  discard saved.item

proc escape(a: var seq[int]): tuple[item: lent int] {.used.} =
  var data = @[1, 2]
  let saved = readPart(data)
  return saved

proc escapeWritable(a: var seq[int]): tuple[item: var int] {.used.} =
  var data = @[1, 2]
  let saved = writePart(toMutOpenArray(data))
  result = saved
