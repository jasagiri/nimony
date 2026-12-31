{.feature: "lastViewRead".}
import std / [syncio, os]
proc main() =
  var n = 0
  var s = @[10, 20]
  let v = s.toOpenArray()
  let first {.used.} = v[0]
  let last {.used.} = v[1]
  while true:
    n += 1
    echo "v2 ", first, " ", last, " ", v[0], " ", v[1], " ", n
    flushFile stdout
    sleep 5
main()
