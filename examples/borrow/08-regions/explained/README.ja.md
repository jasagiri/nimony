# 一つの配列を、二つの部分に分けて同時に変更できるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/08-regions)

**両方の区間をまとめて借りる。境界が正しく、重なりも無いときだけ手に入る。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 手作業で確かめる

1 段目は何も写さないが、境界をすべて手作業で確かめる。`strip` には、どの行からも書ける。

<!-- source: ../step1.nim -->
```nim
proc light(stop, start: int) =
  var strip = [0, 0, 0, 0, 0, 0]
  var status = "lit"
  if stop < 0 or stop > strip.len or start < 0 or start > strip.len:
    status = "invalid"
  elif stop > start:
    status = "overlap"
  else:
    for i in 0 ..< stop: strip[i] = 1
    for i in start ..< strip.len: strip[i] = 2
  echo status, " ", strip[0], strip[1], strip[2], strip[3], strip[4], strip[5]
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
lit 110222
lit 111222
overlap 000000
invalid 000000
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc light(stop, start: int) =
  var strip = [0, 0, 0, 0, 0, 0]
  var status = "lit"
  block:
    var zones = strip.tryBorrowDisjoint([(0, stop), (start, strip.len)])
    case zones.status
    of regionsReady:
      paint(zones.parts[0], zones.parts[1])
      when defined(borrowConflict):
        strip[0] = 3  # rejected
    of overlappingRegions: status = "overlap"
    of invalidBounds: status = "invalid"
  echo status, " ", strip[0], strip[1], strip[2], strip[3], strip[4], strip[5]
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/08-regions/step2.nim(24, 9) Error: 'strip' is borrowed and cannot be mutated [in code expanded from lib/std/system.nim(39, 4)] [pass --verbose for the Final IR]
```

## なぜ安全か

境界は動かすまで分からないので、貸し出す前に、動かしながら確かめる。確かめた後は、区間どうしがぶつかることは無い。`MutRegion` は自分の長さを知っていて、その外の添字を使うとプログラムが止まる。

## どこまでできるか

- 状態は必ず見る。失敗したとき、`parts` は空になっている。
- 一か所で二つに切るだけなら、21 の `splitAtMut` のほうが短い。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `light(4, 2)` は何を表示し、`strip` の中身はどうなるか。
<details><summary>答え</summary><code>overlap 000000</code>。一つも点灯していない。</details>

2. (0, 3) と (3, 6) は重なるか。
<details><summary>答え</summary>重ならない。二つ目の数は、含まれない最初の位置。</details>

3. `zones` が `var` なのはなぜか。
<details><summary>答え</summary><code>paint</code> が区間を通して書くから。区間に書けるのは、その持ち主だけ。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 08-regions 2
examples/borrow/try.sh reject 08-regions
```
