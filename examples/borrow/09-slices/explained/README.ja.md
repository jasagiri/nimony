# `cursor` までを借りた後で、`cursor` を進めたらどうなるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/09-slices)

**区間の終わりは、作ったときのまま変わらない。検査もそれを知っていて、その続きを別に貸せる。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc calibrate(lastOffset: int) =
  if lastOffset >= 0 and lastOffset < 5:
    var record = [1, 2, 11, 22, 13, 24]
    var offsets: seq[int] = @[]
    for i in 0 .. lastOffset: offsets.add record[i]
    let readings = record.toMutOpenArray(lastOffset + 1, 5)
    for i in 0 ..< readings.len:
      readings[i] = readings[i] - offsets[i mod offsets.len]
    stdout.write "corrected"
    for i in 0 ..< readings.len:
      stdout.write ' '
      stdout.write readings[i]
    stdout.write '\n'
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
corrected 10 20 12 22
corrected 1 10 21 12 23
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc calibrate(lastOffset: int) =
  if lastOffset >= 0 and lastOffset < 5:
    var record = [1, 2, 11, 22, 13, 24]
    var cursor = lastOffset
    let offsets = record.toOpenArray(0, cursor)
    when defined(borrowConflict):
      let readings = record.toMutOpenArray(cursor, 5)  # rejected
    else:
      inc cursor
      let readings = record.toMutOpenArray(cursor, 5)
    for i in 0 ..< readings.len:
      readings[i] = readings[i] - offsets[i mod offsets.len]
    stdout.write "corrected"
    for i in 0 ..< readings.len:
      stdout.write ' '
      stdout.write readings[i]
    stdout.write '\n'
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/09-slices/step2.nim(17, 22) Error: 'record' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

一つの配列の区間を二つ借りるには、一つ目が二つ目より前で終わることを、検査が証明しなければならない。検査は `offsets` を作ったときの `cursor` の値を覚えている。`inc cursor` の後の値はそれより一つ大きいので、同じ要素を含むことは無い。

## どこまでできるか

- 証明はコンパイル中に行う。確かめていない数が外から来るなら 08 を使う。
- この例では `lastViewRead` も有効にしている。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. 図は `calibrate(1)` のもの。`calibrate(0)` では境目はどこか。
<details><summary>答え</summary>位置 0 と 1 の間。<code>offsets</code> の要素は一つになる。</details>

2. `inc cursor` を `cursor += 2` に変えたらどうか。
<details><summary>答え</summary>重なりはしないが、測定値が一つ抜ける。</details>

3. 断られる行は、なぜ一つ手前から始まるのか。
<details><summary>答え</summary>そこではまだ、<code>cursor</code> が最後の補正値の位置だから。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 09-slices 2
examples/borrow/try.sh reject 09-slices
```
