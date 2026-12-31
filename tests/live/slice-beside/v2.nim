{.feature: "lastViewRead".}
import std / [syncio, os]
proc main() =
  var n = 0
  var seats = @[1, 2, 3, 4]
  var cut = 2
  let front = seats.toMutOpenArray(0, cut - 1)
  while true:
    n += 1
    let back = seats.toMutOpenArray(2, 3)
    front[0] = 20
    back[0] = 30
    echo "v2 ", front[0], " ", front[1], " ", back[0], " ", n
    flushFile stdout
    sleep 5
main()
