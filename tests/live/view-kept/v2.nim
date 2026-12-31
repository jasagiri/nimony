import std / [syncio, os]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  let shown = first.toOpenArray()
  while true:
    n += 1
    second.add n
    echo "v2 ", shown[1], " ", shown[0], " ", n
    flushFile stdout
    sleep 5
main()
