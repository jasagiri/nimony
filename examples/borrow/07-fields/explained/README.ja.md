# よその変数を変更する窓口を、フィールドにできるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/07-fields)

**できる。`var int` のフィールドは元の変数に書き、`lent int` のフィールドは元の変数を読む。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 写しで計算する

1 段目は数の写しで計算し、最後に書き戻す。

<!-- source: ../step1.nim -->
```nim
proc sell() =
  var available = 12
  block:
    var counter = Counter(seats: available)
    counter.seats -= 3
    block:
      let receipt = Receipt(sold: 3, remaining: counter.seats)
      echo "sold ", receipt.sold, ", seats left ", receipt.remaining
    dec counter.seats
    available = counter.seats
  echo "after next sale ", available
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
sold 3, seats left 9
after next sale 8
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc sell() =
  var available = 12
  block:
    let counter = Counter(seats: available)
    counter.seats -= 3
    block:
      let receipt = Receipt(sold: 3, remaining: counter.seats)
      when defined(borrowConflict):
        dec counter.seats  # rejected
      echo "sold ", receipt.sold, ", seats left ", receipt.remaining
    dec counter.seats
  echo "after next sale ", available
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/07-fields/step2.nim(26, 20) Error: 'counter' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

残席数は一つだけで、書き戻す写しが無い。`var` のフィールドは排他の貸し出しで、`counter` が生きている間は `available` に直接さわれない。そこからさらに読むだけのフィールドへ貸すこともでき、それが終わるまでは `counter` からも書けない。

## どこまでできるか

- `{.feature: "borrowedFields".}` で有効にする。
- このフィールドを持つオブジェクトは、元の変数より長く生きる所には保存できない。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. ブロックの直後の `available` はいくつか。
<details><summary>答え</summary>8。12 席のうち、三席と一席が売れた。</details>

2. `counter` は `let` なのに書けるのはなぜか。
<details><summary>答え</summary>固定されるのは <code>seats</code> の指す先。その先の数は変えられる。</details>

3. 1 段目で起きうる間違いで、ここでは起きないのは何か。
<details><summary>答え</summary><code>available = counter.seats</code> の書き忘れ。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 07-fields 2
examples/borrow/try.sh reject 07-fields
```
