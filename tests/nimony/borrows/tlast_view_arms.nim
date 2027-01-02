{.feature: "lastViewRead".}
import std/syncio

proc sameJoin(ok: bool) =
  var data = @[1, 2]
  let v = data.toOpenArray()
  if ok:
    echo v[0]
    data.add 3
  else:
    let x = v[1]
    data.add x + 2
  echo data[2]

proc onlyElse(ok: bool) =
  var data = @[5, 6]
  let v = data.toOpenArray()
  if ok:
    data.add 7
    return
  else:
    echo v[1]
    data.add 8
  echo data[2]

sameJoin(true)
sameJoin(false)
onlyElse(true)
onlyElse(false)
