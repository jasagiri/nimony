import std / [borrowed, syncio, os]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  var shown = first.borrowAt(1)
  while true:
    n += 1
    shown = second.borrowAt(1)
    echo "v1 ", shown.get, " ", n
    flushFile stdout
    sleep 5
main()
