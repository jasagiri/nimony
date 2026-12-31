## Check two lighting zones by hand
## The first zone stops just before stop, the second starts at start.
## Check both bounds and overlap before switching on even one lamp.
##
## 左の照明は stop の手前まで、右の照明は start から点灯する。
## 一部だけ点灯してしまわないよう、両方の境界と重なりを先に確かめる。

import std/syncio

proc light(stop, start: int) =
  var strip = [0, 0, 0, 0, 0, 0]
  var status = "lit"
  if stop < 0 or stop > strip.len or start < 0 or start > strip.len:
    status = "invalid"
  elif stop > start:
    status = "overlap"
  else:
    for i in 0 ..< stop: strip[i] = 1
    for i in start ..< strip.len: strip[i] = 2
  echo status, " ", strip[0], strip[1], strip[2], strip[3], strip[4], strip[5]

light(2, 3)
light(3, 3)
light(4, 2)
light(2, 7)
