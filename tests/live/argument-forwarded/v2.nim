import std / [syncio, os]
proc writeLabel(dest: var string; name: string) {.noinline.} =
  dest = "v2 "
  dest.add name
  dest.add " here"
proc main() =
  var n = 0
  var fields = @["draft", "Mina"]
  while true:
    n += 1
    writeLabel(fields[0], fields[1])
    echo fields[0], " ", n
    flushFile stdout
    sleep 5
main()
