import std / [syncio, os]
type Display = object
  samples: openArray[int]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  var screen = Display(samples: first.toOpenArray())
  while true:
    n += 1
    screen.samples = second.toOpenArray()
    echo "v1 ", screen.samples[0], " ", n
    flushFile stdout
    sleep 5
main()
