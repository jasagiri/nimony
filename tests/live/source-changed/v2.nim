import std / [syncio, os]
var n = 0
proc pick(requests, tracks: var seq[int]): ptr int {.noinline.} =
  sleep 1
  result = addr tracks[0]
proc wait() {.noinline.} = sleep 300
proc play() {.noinline.} =
  var requests = @[1, 2, 3]
  var tracks = @[41, 42, 43]
  wait()
  block:
    let first = pick(requests, tracks)
    {.cast(assumeSync).}:
      n += 1
      echo "v2 ", first[], " ", n
    flushFile stdout
proc main() =
  while true: play()
main()
