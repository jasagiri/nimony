import std / [syncio, os]
var n = 0
proc pick(requests, tracks: openArray[int]): openArray[int] from (requests) {.noinline.} =
  sleep 1
  result = requests
type Picker = proc(requests, tracks: openArray[int]): openArray[int] from (requests)
var picker: Picker = pick
proc wait() {.noinline.} = sleep 300
proc play() {.noinline.} =
  var requests = @[1, 2, 3]
  var tracks = @[41, 42, 43]
  wait()
  block:
    var use: Picker = pick
    {.cast(assumeSync).}: use = picker
    let queue = use(requests.toOpenArray(), tracks.toOpenArray())
    tracks.setLen 400
    var other = @[97, 98, 99]
    if other.len == 0: quit 3
    {.cast(assumeSync).}:
      n += 1
      echo "v2 ", queue[0], " ", queue[2], " ", n
    flushFile stdout
proc main() =
  while true: play()
main()
