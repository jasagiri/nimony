type Box = object
  data: openArray[int]

var saved: openArray[int]

proc save(a: openArray[int]) = saved = a
proc saveField(b: Box) = saved = b.data
proc saveVar(a: var seq[int]) = saved = toOpenArray(a)
proc store(b: var Box; a: openArray[int]) = b.data = a
proc output(a: openArray[int]; v: out openArray[int]) = v = a

proc main =
  var a = @[1]
  var b = Box(data: [])
  save(a)
  saveField(b)
  saveVar(a)
  store(b, a)
  output(a, b.data)

main()
{.feature: "assumeSync".}
