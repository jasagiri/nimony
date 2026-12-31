## Copy each timetable onto a departure board
## A copied list stays readable while a dispatcher adds trains. Even a board
## that stays up for a minute needs a second copy of every departure.
##
## 発車案内板に各路線の時刻表をコピーする。
## 運行担当者が増便しても表示中の時刻は変わらない。
## ただし、短時間の表示にも全便の時刻を二重に持つ。

import std/[syncio, tables]

proc snapshot(minutes: openArray[int]): seq[int] =
  result = @[]
  for minute in minutes:
    result.add minute

proc departures() =
  var local = @[10, 30]
  var express = @[15, 45]
  var board = initTable[string, seq[int]]()
  board["local"] = snapshot(local)
  board["express"] = snapshot(express)

  board.del("local")
  local.add 50
  express.add 55
  echo "local trains ", local.len
  echo "express trains on display ", board.getOrQuit("express").len
  echo "express trains scheduled ", express.len

departures()
