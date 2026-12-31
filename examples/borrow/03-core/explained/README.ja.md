# 一つの列を選んだとき、ほかの列も変更できないままか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/03-core)

**そうはならない。貸し出しが残るのは、選んだ view の出どころになりうる配列だけ。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc display(index: int) =
  var faulty = @[0, 0]
  var repaired = @[11, 12]
  var other = @[21, 22]
  var times = @[100, 200]
  var selected: seq[int] = @[]
  block:
    var channels = [Channel(samples: faulty, times: times),
                    Channel(samples: other, times: times)]
    channels[0].samples = repaired
    for sample in channels[index].samples:
      selected.add sample
  faulty.add 1
  times.add 300
  echo "channel ", index, " last ", selected[1], " ticks ", times.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
channel 0 last 12 ticks 3
channel 1 last 22 ticks 3
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc display(index: int) =
  var faulty = @[0, 0]
  var repaired = @[11, 12]
  var other = @[21, 22]
  var times = @[100, 200]
  let selected = block:
    var channels = [Channel(samples: faulty, times: times),
                    Channel(samples: other, times: times)]
    channels[0].samples = repaired
    channels[index].samples
  faulty.add 1
  times.add 300
  when defined(borrowConflict):
    repaired.add 13  # rejected
  echo "channel ", index, " last ", selected[1], " ticks ", times.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/03-core/step2.nim(28, 5) Error: 'repaired' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

配列の要素とフィールドのそれぞれに、貸し手の一覧がある。`index` は動かすまで分からないので、結果には全チャンネルの `samples` の貸し手、つまり `repaired` と `other` が残る。`times` の貸し手は含まれない。

## どこまでできるか

- 添字が定数でなければ、読むのは片方だけでも `repaired` と `other` の両方が貸し出し中になる。
- `faulty` が空くのは、配列の中のその場所に別の view を入れたから。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `faulty.add 1` の隣に `other.add 23` を置けるか。
<details><summary>答え</summary>置けない。<code>index</code> が 1 なら、<code>selected</code> は <code>other</code> を読む。</details>

2. `repaired` の行が無かったらどうなるか。
<details><summary>答え</summary><code>faulty</code> が貸し出し中のままなので、<code>faulty.add 1</code> が断られる。</details>

3. `times` が最初に貸し出し中になるのはなぜか。
<details><summary>答え</summary>ブロックの中のチャンネルが view を持つから。ブロックと一緒に終わる。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 03-core 2
examples/borrow/try.sh reject 03-core
```
