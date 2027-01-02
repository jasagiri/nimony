## Replace the packet on the display
## The display borrows its latest packet. When a new packet replaces it,
## the old buffer is free for reuse. Growing the new buffer too early could
## move the samples before the display has finished reading them.
##
## 表示器は最新のパケットだけを借りる。表示を差し替えた時点で、古い受信バッファを
## 再利用できる。新しい方に追記すると、集計を終える前に測定値の格納先が
## 移るおそれがあるため、表示が終わるまで待つ。

import std/syncio

type
  Packet = object
    channel: int
    samples: openArray[int]
  Display = object
    current: Packet

proc decode(buffer: seq[int]): Packet =
  Packet(channel: buffer[0], samples: buffer.toOpenArray(1, buffer.len - 1))

proc report(packet: Packet) =
  var total = 0
  for value in packet.samples:
    total += value
  echo "channel ", packet.channel, " total ", total

proc receive() =
  var previous = @[6, 10]
  var buffer = @[7, 12, 14, 16]
  block:
    var screen = Display(current: decode(previous))
    screen.current = decode(buffer)
    previous.add 9
    when defined(borrowConflict):
      buffer.add 8  # rejected
    report(screen.current)
  buffer.add 8
  echo "buffer length ", buffer.len

receive()
