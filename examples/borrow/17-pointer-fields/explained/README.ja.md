# ポインター越しに一つのフィールドを貸したとき、ほかのフィールドは変更できるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/17-pointer-fields)

**できる。貸したのは `lap` だけなので、`runner` は変更できる。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc announce() =
  var watch = Watch(lap: 42, runner: 7)
  let card = Card(time: watch.lap)
  inc watch.runner
  echo "lap ", card.time
  echo "runner ", watch.runner
  watch.lap = 43
  echo "next lap ", watch.lap
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
lap 42
runner 8
next lap 43
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc announce() =
  var watch = Watch(lap: 42, runner: 7)
  block:
    let timer = addr watch
    let display = timer
    let card = Card(time: display.lap)
    inc watch.runner
    when defined(borrowConflict):
      watch.lap = 0  # rejected
    echo "lap ", card.time
    echo "runner ", watch.runner
  watch.lap = 43
  echo "next lap ", watch.lap
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/17-pointer-fields/step2.nim(27, 12) Error: 'watch' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

貸し出しは、値までの道をすべて覚えている。`display` から `timer`、`watch` を経て、その中の `lap` まで。`runner` は、変数から行ってもポインターから行っても、別の場所になる。

## どこまでできるか

- `{.feature: "borrowedFields".}` が要る。
- 貸し出しに使うポインターは `let` でなければならない。移せるポインターだと、フィールドを作る所で断られる。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. 代わりに `timer.lap = 0` と書けば通るか。
<details><summary>答え</summary>通らない。道が違うだけで、同じ場所。</details>

2. `timer.runner = 9` は通るか。
<details><summary>答え</summary>通る。<code>inc watch.runner</code> が通るのと同じ理由。</details>

3. 1 段目は何を写したか。
<details><summary>答え</summary>数を一つ。得をするのは大きいフィールドのときで、ここでは規則を見せている。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 17-pointer-fields 2
examples/borrow/try.sh reject 17-pointer-fields
```
