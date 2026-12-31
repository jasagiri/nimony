{.feature: "lastViewRead".}
import std/syncio

proc useOnce() =
  var data = @[1, 2]
  let p = addr data
  let alias = p
  let view = alias[].toOpenArray()
  let first = view[0]
  data.add first
  echo data.len

useOnce()
