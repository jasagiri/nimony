import std / [syncio, os]
type Screen = ref object
  pixels: openArray[int]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  let screen = Screen(pixels: first.toOpenArray())
  while true:
    n += 1
    screen.pixels = second.toOpenArray()
    echo "v1 ", screen.pixels[0], " ", n
    flushFile stdout
    sleep 5
main()
