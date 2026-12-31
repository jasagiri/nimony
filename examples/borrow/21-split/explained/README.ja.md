# 一部を貸して、後で全体を返してもらうには

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/21-split)

**区間を分割する。半分どうしが生きている間は全体が使えず、無くなると戻ってくる。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 添字で分ける

1 段目は何も写さないが、どの呼び出しからも山札全体に手が届く。

<!-- source: ../step1.nim -->
```nim
proc deal(cut: int) =
  var deck = @[0, 0, 0, 0, 0]
  number(deck, 0, cut, 10)
  number(deck, cut, deck.len, 20)
  deck[0] = 99
  deck.add 7
  echo "cut ", cut, ": ", deck[0], " ", deck[1], " ", deck[2], " ", deck[3], " ", deck[4]
  echo "cards ", deck.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
cut 2: 99 11 20 21 22
cards 6
cut 3: 99 11 12 20 21
cards 6
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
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
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/21-split/step2.nim(21, 9) Error: 'table' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

貸し出しは入れ子になっている。`deck` が `table` に貸し、`table` が `halves` に貸す。終わるのはその逆の順。`splitAtMut` は切る位置を一度だけ確かめるので、`cut` がいくつでも、半分どうしは重ならない。

## どこまでできるか

- 切る位置が山札の外だと、プログラムが止まる。止めずに結果を受け取りたいなら 08 を使う。
- 区間は写せず、さらに貸すことしかできない。たとえば `reborrow(first, past)` を使う。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. 二回の `number` を同時に動かしてもよいか。
<details><summary>答え</summary>触れるものに共通の部分が無いので、理屈の上ではよい。スレッドを使う例は 19。</details>

2. `cut` が 3 のとき、`halves.right[0]` は山札のどこか。
<details><summary>答え</summary>山札の位置 3。区間の添字は 0 から数える。</details>

3. ブロックが二つあるのはなぜか。
<details><summary>答え</summary>内側が半分どうしを終わらせ、外側が table を終わらせる。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 21-split 2
examples/borrow/try.sh reject 21-split
```
