{.feature: "lastViewRead".}
import std/syncio

proc sibling(ok: bool) =
  var data = @[1, 2]
  let v = data.toOpenArray()
  if ok:
    data.add 3
    return
  else:
    data.add 4
    echo v[0]

proc after(ok: bool) =
  var data = @[5, 6]
  let v = data.toOpenArray()
  if ok:
    echo v[0]
    data.add 7
  echo v[1]

sibling(true)
after(false)
