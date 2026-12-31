## Copy the samples for each new packet
## The first number selects a channel. Copying the other numbers into a
## display packet lets the receiver reuse either buffer immediately.
## Updating the display requires a full copy each time.
##
## 先頭の値がチャンネル番号で、残りは測定値だ。測定値を表示用の
## パケットに複製すれば、どちらの受信バッファもすぐに再利用できる。
## ただし表示を更新するたびに全件のコピーが必要だ。

import std/syncio

type
  Packet = object
    channel: int
    samples: seq[int]
  Display = object
    current: Packet

proc decode(buffer: seq[int]): Packet =
  result = Packet(channel: buffer[0], samples: @[])
  for i in 1 ..< buffer.len:
    result.samples.add buffer[i]

proc report(packet: Packet) =
  var total = 0
  for value in packet.samples:
    total += value
  echo "channel ", packet.channel, " total ", total

proc receive() =
  var previous = @[6, 10]
  var buffer = @[7, 12, 14, 16]
  var screen = Display(current: decode(previous))
  screen.current = decode(buffer)
  previous.add 9
  buffer.add 8
  report(screen.current)
  echo "buffer length ", buffer.len

receive()
