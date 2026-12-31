## Keep the receipt tied to the original order
## Both pointers start at the first order. Redirecting active lets the
## cashier add a new item to the next order. The printer still points at
## the first one. Growing it could leave the receipt reading moved storage.
##
## 二つのポインタが最初の注文を指している。会計用だけを次の注文に
## 向ければ、新しい明細を追加できる。印刷用はまだ最初の注文を指す。
## そこから追記すると、レシートが読む明細の格納先が移るおそれがある。

import std/syncio

proc checkout() =
  var first = @[30, 15]
  var next: seq[int] = @[]
  var active = addr first
  let printer = active
  let receipt = printer[].toOpenArray()
  active = addr next
  active[].add 12
  when defined(borrowConflict):
    let adjustment = printer
    adjustment[].add 7  # rejected
  echo "invoice ", receipt[0] + receipt[1]
  echo "next order ", next[0]

checkout()
