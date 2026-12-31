import std / [syncio, os]
var n = 0
proc pick(requests, tracks: var seq[int]): ptr int {.establishesBorrow, noinline.} =
  sleep 1
  result = addr requests[0]
proc wait() {.noinline.} = sleep 300
proc play() {.noinline.} =
  var requests = @[1, 2, 3]
  var tracks = @[41, 42, 43]
  wait()
  block:
    let first = pick(requests, tracks)
    tracks.setLen 400
    var other = @[97, 98, 99]
    if other.len == 0: quit 3
    {.cast(assumeSync).}:
      n += 1
      echo "v1 ", first[], " ", n
    flushFile stdout
proc main() =
  while true: play()
main()
