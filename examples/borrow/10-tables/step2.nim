## Release one timetable at a time
## Each key borrows its own list. Removing "local" lets the dispatcher add
## a local train. Growing "express" could move the list still on display,
## so that change must wait until its entry is gone.
##
## 発車案内板のキーごとに時刻表を借りる。普通列車の表示を消せばすぐに増便できる。
## 急行の時刻表はまだ表示中なので、追記で格納先が変わると表示が壊れる。
## 急行も表示を消してから追記する。

import std/[syncio, tables]

proc departures() =
  var local = @[10, 30]
  var express = @[15, 45]
  var board = initTable[string, openArray[int]]()
  board["local"] = local.toOpenArray()
  board["express"] = express.toOpenArray()

  board.del("local")
  local.add 50
  when defined(borrowConflict):
    express.add 55  # rejected
  echo "local trains ", local.len
  echo "express trains on display ", board.getOrQuit("express").len

  board.del("express")
  express.add 55
  echo "express trains scheduled ", express.len

departures()
