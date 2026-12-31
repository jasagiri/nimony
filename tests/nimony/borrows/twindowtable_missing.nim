import std/windowtables

proc main =
  var values = @[1]
  let t = initWindowTable[int, int](values)
  let missing = t.getWindow(0)
  discard missing.len

main()
