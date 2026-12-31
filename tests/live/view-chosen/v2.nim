import std / [syncio, os]
type Channel = object
  samples: openArray[int]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  let selected = block:
    let channels = [Channel(samples: first.toOpenArray()), Channel(samples: second.toOpenArray())]
    channels[0].samples
  while true:
    n += 1
    second.add n
    echo "v2 ", selected[1], " ", n
    flushFile stdout
    sleep 5
main()
