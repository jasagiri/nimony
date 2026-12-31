# 二つの名前が同じオブジェクトを指すとき、片方から view を替えると、もう片方はどうなるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/11-heap)

**両方が新しい view を見て、古いバッファは空く。検査は名前でなく、オブジェクトを追う。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc switchFrame(fromDesk: bool) =
  var previous = @[10, 20]
  var current = @[70, 80]
  let screen = Screen(pixels: copyFrame(previous))
  let controls = Controls(desk: screen, remote: screen)
  echo "before ", controls.desk.pixels[0]
  let selected = if fromDesk: controls.desk else: controls.remote
  selected.pixels = copyFrame(current)

  previous[0] = 0
  current[0] = 0
  echo "desk ", controls.desk.pixels[0], " remote ", controls.remote.pixels[0]
  echo "recycled ", previous[0]
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
before 10
desk 70 remote 70
recycled 0
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc switchFrame(fromDesk: bool) =
  var previous = @[10, 20]
  var current = @[70, 80]
  let screen = Screen(pixels: previous.toOpenArray())
  let controls = Controls(desk: screen, remote: screen)
  echo "before ", controls.desk.pixels[0]
  let selected = if fromDesk: controls.desk else: controls.remote
  selected.pixels = current.toOpenArray()

  previous[0] = 0
  when defined(borrowConflict):
    current[0] = 0  # rejected
  echo "desk ", controls.desk.pixels[0], " remote ", controls.remote.pixels[0]
  echo "recycled ", previous[0]
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/11-heap/step2.nim(29, 5) Error: 'current' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

`if` のどちらの枝も、ここで作った一つのオブジェクトに着く。だから代入は必ずその view を置き換え、`previous` を読むものは残らない。違うオブジェクトに着くかもしれないなら、古い貸し出しは残る。

## どこまでできるか

- オブジェクトは同じ手続きの中で作る。外から来たものは、ほかに誰が持っているか分からない。
- バッファより長く生きる所には保存できない。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. 使ったのは `remote` なのに、`desk` が 70 を表示するのはなぜか。
<details><summary>答え</summary>どちらも同じ <code>Screen</code> で、<code>pixels</code> は一つしか無いから。</details>

2. `desk` と `remote` が別々の画面だったらどうなるか。
<details><summary>答え</summary>片方はまだ <code>previous</code> を映しているので、変更は断られる。</details>

3. この検査は、プログラムが動いている間に行われるか。
<details><summary>答え</summary>行われない。すべてコンパイル中に済む。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 11-heap 2
examples/borrow/try.sh reject 11-heap
```
