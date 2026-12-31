# スレッドがポインターの指す配列を読んでいる間に、ポインターを移してよいか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/18-pointer-tasks)

**よい。録音は次の配列で始められ、読んでいるほうの配列は変更できないまま。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc record() {.raises.} =
  let pool = newBorrowPool(1)
  var clip = @[9, 0, 8, 1]
  var next: seq[int] = @[]
  var copy: seq[int] = @[]
  for level in clip: copy.add level
  block:
    var job = submitOwned(move(copy), pool, 0, quiet, 2)
    next.add 7
    echo "quiet frames ", job.finishBorrowed().value
  echo "next frames ", next.len
  pool.shutdown()
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
quiet frames 2
next frames 1
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc record() {.raises.} =
  let pool = newBorrowPool(1)
  var clip = @[9, 0, 8, 1]
  var next: seq[int] = @[]
  var recorder = addr clip
  let original = recorder
  block:
    var job = submitBorrowed(recorder[].toOpenArray(), pool, 0, quiet, 2)
    doAssert job.waitBorrowed().phase == taskPaused
    recorder = addr next
    recorder[].add 7
    when defined(borrowConflict):
      original[].add 7  # rejected
    echo "quiet frames ", job.finishBorrowed().value
  original[].setLen 0
  echo "next frames ", next.len
  pool.shutdown()
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/18-pointer-tasks/step2.nim(29, 7) Error: 'clip' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

13 と 14 を合わせたもの。貸し出しは、タスクを渡したときの `clip` に付き、タスクの取っ手が持ち続ける。その後で `recorder` がどこを指しても関係が無い。

## どこまでできるか

- 13 と 14 の限界が、両方とも当てはまる。
- タスクを渡して受け取るのは一つのスレッド。取っ手は共有できない。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `original` は何のためにあるか。
<details><summary>答え</summary><code>recorder</code> が移った後で、<code>clip</code> に戻るため。</details>

2. `clip` を空にできるのはいつか。
<details><summary>答え</summary>ブロックの後。取っ手が無くなり、ワーカーも読んでいない。</details>

3. `cancelBorrowed` を呼べば、その場で空にできるか。
<details><summary>答え</summary>できない。22 のとおり、貸し出しは取っ手がある間続く。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 18-pointer-tasks 2
examples/borrow/try.sh reject 18-pointer-tasks
```
