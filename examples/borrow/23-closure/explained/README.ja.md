# コールバックが view を捕まえると、何が変更できなくなるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/23-closure)

**その view の元の配列。コールバックがある間は変更できない。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc round() =
  var points = @[3, 1]
  var copy: seq[int] = @[]
  for p in points: copy.add p
  let score = proc(team: int): int {.closure.} = copy[team]
  points.add 2
  echo "home ", score(0), ", guests ", score(1)
  echo "entries ", points.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
home 3, guests 1
entries 3
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc round() =
  var points = @[3, 1]
  block:
    let view = points.toOpenArray()
    let score = proc(team: int): int {.closure.} = view[team]
    when defined(borrowConflict):
      points.add 2  # rejected
    echo "home ", score(0), ", guests ", score(1)
  points.add 2
  echo "entries ", points.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/23-closure/step2.nim(16, 7) Error: 'points' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

クロージャは、捕まえたものをフィールドに持つオブジェクトのようなもの。だから規則は 02 と同じで、クロージャを持つ者が view を持つ。配列は、ブロックと一緒にクロージャが無くなるまで貸し出し中になる。

## どこまでできるか

- コールバックを使えるのは、作った手続きの中だけ。ほかの手続きに渡したり返したりすると、そこで保存されうるので断られる。
- 外へ渡すコールバックには、1 段目のように写しを持たせる。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. 先に `let` で受けた `points[0]` を捕まえるなら、どうなるか。
<details><summary>答え</summary>それは独立した数なので、何も貸し出さない。</details>

2. 1 段目がブロック無しで動くのはなぜか。
<details><summary>答え</summary>コールバックは自分の配列を持っていて、<code>points</code> に関係しないから。</details>

3. 断られる行は、動かすたびに害があるか。
<details><summary>答え</summary>無いこともある。害が出るのは、広げるために配列が移ったときだけ。だから、この種の不具合は試験で見つけにくい。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 23-closure 2
examples/borrow/try.sh reject 23-closure
```
