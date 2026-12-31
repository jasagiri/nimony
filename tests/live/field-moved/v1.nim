{.feature: "borrowedFields".}
import std / [syncio, os]
type Card = object
  time: lent int
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  var card = Card(time: first[1])
  while true:
    n += 1
    card = Card(time: second[1])
    echo "v1 ", card.time, " ", n
    flushFile stdout
    sleep 5
main()
