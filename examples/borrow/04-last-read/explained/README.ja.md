# 最後の値を読んだら、すぐに書いてよいか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/04-last-read)

**`lastViewRead` を付ければよい。貸し出しは、ブロックの終わりでなく、最後に読んだ所で終わる。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc finish() =
  var times = @[5, 7, 6]
  var average = 0
  block:
    let laps = times.toOpenArray()
    average = (laps[0] + laps[1] + laps[2]) div laps.len
  times.add average
  echo "pace ", times[3]
  echo "entries ", times.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
pace 6
entries 4
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc finish() =
  var times = @[5, 7, 6]
  let laps = times.toOpenArray()
  when defined(borrowConflict):
    times.add 0  # rejected
  let first = laps[0]
  let second = laps[1]
  let third = laps[2]
  let average = (first + second + third) div laps.len
  times.add average
  echo "pace ", times[3]
  echo "entries ", times.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/04-last-read/step2.nim(17, 5) Error: 'times' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

検査は、その行の後に何が動きうるかを見る。`third` の後には、`laps` の要素を読む道が無い。だから `times` が別の場所へ移っても、誰も困らない。`laps.len` は view 自身が持つ数で、`times` には触れない。

## どこまでできるか

- `{.feature: "lastViewRead".}` で有効にする。
- 手元の view で、単純な値を読む場合に限る。どこかに保存したり渡したりした view の貸し出しは縮まない。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `times.add average` の後で `laps[0]` を表示するとどうなるか。
<details><summary>答え</summary>後に読み取りがあるので、<code>times.add</code> が断られる。</details>

2. 毎周 `laps` を読むループの中ではどうか。
<details><summary>答え</summary>ある周の最後の読み取りの後に次の周の読み取りがあるので、貸し出しはループの間ずっと続く。</details>

3. プログラムは速くなるか。
<details><summary>答え</summary>ならない。変わるのは検査だけで、コードは同じ。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 04-last-read 2
examples/borrow/try.sh reject 04-last-read
```
