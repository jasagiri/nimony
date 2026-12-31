## Name the playlists a callback may return
## The callback reads the requests but returns a view of a playlist.
## Its type lets us queue the next request immediately. Adding a jazz
## track could move the list the player is reading.
##
## コールバックの型で、借用元をジャズとロックのリストに限定する。
## リクエストはすぐに追加できる。曲を追加すると再生中の配列が別の領域へ
## 移ることがあるため、候補のリストへの追記は拒否される。

import std/syncio

type Picker = proc(requests, jazz, rock: openArray[int]): openArray[int] from (jazz, rock)

proc playlist(requests, jazz, rock: openArray[int]): openArray[int] from (jazz, rock) =
  if requests[requests.len - 1] == 1:
    return jazz
  result = rock

proc queueTracks() =
  var requests = @[1]
  var jazz = @[41, 42]
  var rock = @[31, 32, 33]
  let pick: Picker = playlist
  let queue = pick(requests.toOpenArray(), jazz.toOpenArray(), rock.toOpenArray())
  requests.add 0
  when defined(borrowConflict):
    jazz.add 43  # rejected
  echo "playlist ", queue[0], " ", queue[1]
  echo "requests ", requests.len

queueTracks()
