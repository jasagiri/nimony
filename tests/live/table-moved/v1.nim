import std / [tables, syncio, os]
proc main() =
  var n = 0
  var first = @[10, 20]
  var second = @[30, 40]
  var board = initTable[string, openArray[int]]()
  board["gate"] = first.toOpenArray()
  while true:
    n += 1
    board["gate"] = second.toOpenArray()
    echo "v1 ", board.getOrQuit("gate")[0], " ", n
    flushFile stdout
    sleep 5
main()
