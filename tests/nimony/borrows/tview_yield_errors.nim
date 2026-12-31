type Reader = object
  data: openArray[int]

iterator parts(a, b: openArray[int]): openArray[int] =
  yield b

iterator readers(a, b: openArray[int]): Reader =
  yield Reader(data: b)

iterator local(): openArray[int] =
  var tmp = [1]
  yield toOpenArray(tmp)

proc main =
  var a = @[1]
  var b = @[2]
  for v in parts(a, b): discard v.len
  for r in readers(a, b): discard r.data.len
  for v in local(): discard v.len

main()
