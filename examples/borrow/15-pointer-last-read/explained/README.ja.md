# ポインター越しに読むときも、最後に読んだ所で貸し出しは終わるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/15-pointer-last-read)

**終わる。読み手と書き手は同じ配列を指し、最後の値を読んだ後は、書き手が続けられる。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc scan() =
  var counts = @[2, 8, 3]
  let scanner = addr counts
  var total = 0
  block:
    let row = scanner[].toOpenArray()
    total = row[0] + row[1] + row[2]
  counts.add total
  echo "total ", counts[3]
  echo "lines ", counts.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
total 13
lines 4
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc scan() =
  var counts = @[2, 8, 3]
  let scanner = addr counts
  let writer = scanner
  let row = scanner[].toOpenArray()
  when defined(borrowConflict):
    writer[].add 0  # rejected
  let first = row[0]
  let second = row[1]
  let third = row[2]
  let total = first + second + third
  writer[].add total
  echo "total ", counts[3]
  echo "lines ", counts.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/15-pointer-last-read/step2.nim(19, 5) Error: 'counts' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

04 と 14 を合わせたもの。`writer` と `scanner` がどちらも `counts` を指すことと、`third` の後で `row` の要素を読まないことの両方を、検査が知っている。

## どこまでできるか

- 両方の限界がそのまま当てはまる。渡した view は 04、外から来たポインターは 14 を見る。
- `{.feature: "lastViewRead".}` が要る。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `writer` が別の配列を指していたらどうなるか。
<details><summary>答え</summary>いつでも書ける。</details>

2. 最後の行の後で、`scanner` から `counts` を読んでもよいか。
<details><summary>答え</summary>よい。古い view でなく、そのときの配列を見る。</details>

3. 1 段目の行のうち、要らなくなったのはどれか。
<details><summary>答え</summary>view を囲む <code>block</code>。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 15-pointer-last-read 2
examples/borrow/try.sh reject 15-pointer-last-read
```
