# 配列の一部に、写さずに名前を付けられるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/20-windows)

**`WindowTable` を使う。配列を一度だけ借りて、位置だけを覚える。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc play() =
  var levels = @[3, 5, 8, 2, 9]
  var passages = initTable[string, seq[int]]()
  passages["intro"] = @[levels[0], levels[1]]
  passages["solo"] = @[levels[2], levels[3], levels[4]]
  levels.add 4
  let solo = passages.getOrQuit("solo")
  echo "solo ", solo.len, " levels, starts at ", solo[0]
  echo "recorded ", levels.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
solo 3 levels, starts at 8
recorded 6
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc play() =
  var levels = @[3, 5, 8, 2, 9]
  block:
    var passages = initWindowTable[string, int](levels)
    if not passages.put("intro", 0, 2) or not passages.put("solo", 2, 5):
      echo "no such passage"
    when defined(borrowConflict):
      levels.add 4  # rejected
    let solo = passages.getWindow("solo")
    echo "solo ", solo.len, " levels, starts at ", solo[0]
  levels.add 4
  echo "recorded ", levels.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/20-windows/step2.nim(19, 7) Error: 'levels' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

録音の view が表のフィールドになっているので、表そのものも view になる。区間は、求められたときにそこから切り出す。だから項目は足したり消したりできるが、その間、元の配列は変更できない。

## どこまでできるか

- 区間はすべて一つの配列の一部。複数の配列の view を集めるなら 10 を使う。
- 知らない名前で `getWindow` を呼ぶとプログラムが止まる。境界が合わないとき、`put` は `false` を返す。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `put("solo", 2, 9)` はどうなるか。
<details><summary>答え</summary><code>false</code> を返し、表は変わらない。</details>

2. `intro` と `solo` を両方 `del` したら、`levels` は空くか。
<details><summary>答え</summary>空かない。空になっても、表そのものが view を持っている。</details>

3. 一件にどれだけ場所が要るか。
<details><summary>答え</summary>名前と、数が二つ。区間の長さには関係しない。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 20-windows 2
examples/borrow/try.sh reject 20-windows
```
