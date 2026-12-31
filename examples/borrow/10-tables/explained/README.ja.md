# 表から一件を消すと、その持ち主は空くか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/10-tables)

**空く。貸し出しは鍵ごとに覚えているので、`local` を消せば `local` だけが空く。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc departures() =
  var local = @[10, 30]
  var express = @[15, 45]
  var board = initTable[string, seq[int]]()
  board["local"] = snapshot(local)
  board["express"] = snapshot(express)

  board.del("local")
  local.add 50
  express.add 55
  echo "local trains ", local.len
  echo "express trains on display ", board.getOrQuit("express").len
  echo "express trains scheduled ", express.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
local trains 3
express trains on display 2
express trains scheduled 3
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc departures() =
  var local = @[10, 30]
  var express = @[15, 45]
  var board = initTable[string, openArray[int]]()
  board["local"] = local.toOpenArray()
  board["express"] = express.toOpenArray()

  board.del("local")
  local.add 50
  when defined(borrowConflict):
    express.add 55  # rejected
  echo "local trains ", local.len
  echo "express trains on display ", board.getOrQuit("express").len

  board.del("express")
  express.add 55
  echo "express trains scheduled ", express.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/10-tables/step2.nim(22, 5) Error: 'express' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

検査から見ると、定数の鍵はフィールドのようなもの。`board["local"]` と `board["express"]` は、それぞれ貸し手を持つ別の場所になる。`del` はその片方を空にする。

## どこまでできるか

- 鍵は定数でなければならない。動かすまで分からない鍵は、どの項目でもありうるとみなす。
- 表は、どの持ち主よりも長くは生きられない。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `board.del(name)` のように変数で消したらどうなるか。
<details><summary>答え</summary>どの項目が消えたか分からないので、どちらの持ち主も空かない。</details>

2. `"local"` の下に別の view を入れるとどうなるか。
<details><summary>答え</summary><code>local</code> は空き、新しい持ち主が貸し出し中になる。</details>

3. 2 段目の案内板は、時刻をいくつ持っているか。
<details><summary>答え</summary>一つも持たない。持つのは、場所と長さが二組だけ。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 10-tables 2
examples/borrow/try.sh reject 10-tables
```
