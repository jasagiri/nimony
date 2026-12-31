## Copy the requested playlist
## Listeners request rock with a zero or jazz with a one. Copying the
## chosen track numbers lets the next request arrive immediately.
## Each request copies an entire playlist.
##
## 最後のリクエストが 0 ならロック、1 ならジャズを選ぶ。
## 曲番号を別の配列に写せば次のリクエストをすぐに受け取れるが、
## 選曲のたびに再生リストを丸ごと複製することになる。

import std/syncio

proc playlist(requests, jazz, rock: openArray[int]): seq[int] =
  result = @[]
  if requests[requests.len - 1] == 1:
    for track in jazz:
      result.add track
  else:
    for track in rock:
      result.add track

proc queueTracks() =
  var requests = @[1]
  var jazz = @[41, 42]
  var rock = @[31, 32, 33]
  let queue = playlist(requests, jazz, rock)
  requests.add 0
  echo "playlist ", queue[0], " ", queue[1]
  echo "requests ", requests.len

queueTracks()
