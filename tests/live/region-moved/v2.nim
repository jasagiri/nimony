import std / [borrowregions, syncio, os]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  var part = first.borrowMut
  while true:
    n += 1
    second.add n
    echo "v2 ", part[0], " ", n
    flushFile stdout
    sleep 5
main()
