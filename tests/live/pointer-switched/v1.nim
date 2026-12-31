import std / [syncio, os]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  var active = addr first
  let shown = active[].toOpenArray()
  while true:
    n += 1
    active = addr second
    active[].add n
    echo "v1 ", shown[0], " ", n
    flushFile stdout
    sleep 5
main()
