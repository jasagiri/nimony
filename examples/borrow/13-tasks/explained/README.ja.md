# 別のスレッドに、写さずに配列を読ませられるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/13-tasks)

**読ませられる。タスクの取っ手がある間は、休止中も含めて、配列は変更できない。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc report() =
  var readings = @[23, 30, 32, 27, 31, 29]
  var snapshot: seq[int] = @[]
  for reading in readings:
    snapshot.add reading

  readings.add 34
  echo "urgent ", countHot([26, 35], 0)
  echo "daily ", countHot(snapshot, 0)
  echo "stored ", readings.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
urgent 1
daily 3
stored 7
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc report() {.raises.} =
  let pool = newBorrowPool(1)
  var readings = @[23, 30, 32, 27, 31, 29]
  block:
    var daily = submitBorrowed(readings.toOpenArray(), pool, 0, countHot, 2)
    let checkpoint = daily.waitBorrowed()
    doAssert checkpoint.phase == taskPaused and checkpoint.processed == 2
    when defined(borrowConflict):
      readings.add 34  # rejected
    var urgent = submitOwned(@[26, 35], pool, 0, countHot, 2)
    echo "urgent ", urgent.finishBorrowed().value
    echo "daily ", daily.finishBorrowed().value

  readings.add 34
  echo "stored ", readings.len
  pool.shutdown()
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/13-tasks/step2.nim(25, 7) Error: 'readings' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

取っ手が view を持っているので、view のふつうの規則だけで足りる。取っ手が生きている間は変更できない。取っ手は、無くなるときに、どのワーカーも配列に触れなくなるまで待つ。だから、エラーで抜ける場合も含めて、ブロックをどう抜けても安全になる。

## どこまでできるか

- ワーカーに渡せるのは副作用の無い手続きで、途中の結果は単純な値に限る。
- 休止中のタスクはワーカーを使わない。終わらない処理を渡すと、やはり全体が待たされる。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `finishBorrowed` の後なら、配列は変更できるか。
<details><summary>答え</summary>できない。取っ手の <code>daily</code> が無くなる、ブロックの終わりまで待つ。</details>

2. ワーカーは一つなのに、`urgent` が先に終わるのはなぜか。
<details><summary>答え</summary><code>daily</code> は二件読んだ所で休止し、ワーカーを返したから。</details>

3. `urgent` は何も借りていない。なぜか。
<details><summary>答え</summary><code>submitOwned</code> で、配列ごと渡したから。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 13-tasks 2
examples/borrow/try.sh reject 13-tasks
```
