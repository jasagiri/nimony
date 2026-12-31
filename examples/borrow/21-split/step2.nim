## Lend each half of a deck to one player
## A split gives out two regions that cannot overlap, and neither player can
## reach the other's cards. The dealer gets the deck back when both are done.
##
## 分割すると、重ならない二つの区間が手に入る。どちらの処理からも相手の札には
## 触れない。二人が終えると、山札全体は親の区間に戻る。

import std/[borrowregions, syncio]

proc number(cards: var MutRegion[int]; start: int) =
  for i in 0 ..< cards.len: cards[i] = start + i

proc deal(cut: int) =
  var deck = @[0, 0, 0, 0, 0]
  block:
    var table = deck.borrowMut()
    block:
      var halves = table.splitAtMut(cut)
      number(halves.left, 10)
      when defined(borrowConflict):
        table[0] = 99  # rejected
      number(halves.right, 20)
    table[0] = 99
  deck.add 7
  echo "cut ", cut, ": ", deck[0], " ", deck[1], " ", deck[2], " ", deck[3], " ", deck[4]
  echo "cards ", deck.len

deal(2)
deal(3)
