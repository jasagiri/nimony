import std / [syncio, os]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  var shown = first.toOpenArray()
  while true:
    n += 1
    second.add n
    echo "v2 ", shown[0], " ", shown[1], " ", n
    flushFile stdout
    sleep 5
main()
