## Borrow both lighting zones together
## A single check grants two disjoint regions or leaves every lamp off.
## While the zones are in use, writing via the strip could override either color.
##
## 左右の点灯区間をまとめて検査する。境界で接する区間は許可する。
## 範囲外や重複ならどの照明も点灯しない。
## 別の処理が色を上書きできないよう、借用中は元の配列への書き込みを禁じる。

import std/[borrowregions, syncio]

proc paint(left, right: var MutRegion[int]) =
  for i in 0 ..< left.len: left[i] = 1
  for i in 0 ..< right.len: right[i] = 2

proc light(stop, start: int) =
  var strip = [0, 0, 0, 0, 0, 0]
  var status = "lit"
  block:
    var zones = strip.tryBorrowDisjoint([(0, stop), (start, strip.len)])
    case zones.status
    of regionsReady:
      paint(zones.parts[0], zones.parts[1])
      when defined(borrowConflict):
        strip[0] = 3  # rejected
    of overlappingRegions: status = "overlap"
    of invalidBounds: status = "invalid"
  echo status, " ", strip[0], strip[1], strip[2], strip[3], strip[4], strip[5]

light(2, 3)
light(3, 3)
light(4, 2)
light(2, 7)
