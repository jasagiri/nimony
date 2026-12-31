## Deal two halves of a deck by index
## Each player gets one half and numbers the cards. With the whole deck in
## reach, only careful arithmetic keeps one player out of the other half.
##
## 山札を二つに分け、二人がそれぞれの半分に番号を振る。どちらの処理からも
## 山札全体が見えるので、相手の側に踏み込まないことは添字の計算だけが頼りになる。

import std/syncio

proc number(deck: var seq[int]; first, past, start: int) =
  for i in first ..< past: deck[i] = start + i - first

proc deal(cut: int) =
  var deck = @[0, 0, 0, 0, 0]
  number(deck, 0, cut, 10)
  number(deck, cut, deck.len, 20)
  deck[0] = 99
  deck.add 7
  echo "cut ", cut, ": ", deck[0], " ", deck[1], " ", deck[2], " ", deck[3], " ", deck[4]
  echo "cards ", deck.len

deal(2)
deal(3)
