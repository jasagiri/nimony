# 片方をスレッドが読んでいる間に、もう片方を変更できるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/19-dispatch)

**できる。先に分けて、片方をワーカーに貸し、もう片方を手元に残す。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 確かめてから写す

1 段目は境界を手作業で確かめ、ワーカーには写しを渡す。

<!-- source: ../step1.nim -->
```nim
proc dispatch(pool: BorrowPool; packedEnd, nextStart: int) {.raises.} =
  var queue = @[8, 5, 7, 4]
  if packedEnd < 0 or packedEnd > nextStart or nextStart >= queue.len:
    echo "check the split"
    return
  var packed: seq[int] = @[]
  for i in 0 ..< packedEnd: packed.add queue[i]
  var task = submitOwned(move(packed), pool, 0, sum, 1)
  queue[nextStart] += 2
  echo "packed ", task.finishBorrowed().value
  echo "next ", queue[nextStart]
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
packed 13
next 9
check the split
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc dispatch(pool: BorrowPool; packedEnd, nextStart: int) {.raises.} =
  var queue = @[8, 5, 7, 4]
  var group = queue.tryBorrowDisjoint([(0, packedEnd), (nextStart, queue.len)])
  if group.status != regionsReady or group.parts[1].len == 0:
    echo "check the split"
    return
  var task = submitBorrowed(group.parts[0].readView(), pool, 0, sum, 1)
  discard task.waitBorrowed()
  group.parts[1][0] = group.parts[1][0] + 2
  when defined(borrowConflict):
    group.parts[0][0] = group.parts[0][0] + 2  # rejected
  echo "packed ", task.finishBorrowed().value
  echo "next ", group.parts[1][0]
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/19-dispatch/step2.nim(27, 10) Error: 'group' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

境界は区間を作るときに確かめてある (08)。それからは、二つの区間はそれぞれ別の持ち主になる。`readView` が一つ目を読み取り用に貸し、その貸し出しをタスクの取っ手が持つ。二つ目には関係が無い。

## どこまでできるか

- 区間を使う前に状態を確かめる。`dispatch(pool, 3, 2)` は `check the split` と表示する。
- `borrowregions` と `borrowtasks` を合わせて使うので、`all` のブランチが要る。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. ロック無しで安全なのはなぜか。
<details><summary>答え</summary>スレッドとプログラムが、同じ要素に触れることが無いから。</details>

2. 一つ目の区間を、二つのワーカーが読めるか。
<details><summary>答え</summary>読める。<code>readView</code> の結果を <code>let</code> に取り、同じ view を二回渡す。<code>readView</code> を二回呼ぶと断られる。</details>

3. `readView` は何のために要るか。
<details><summary>答え</summary>区間からは書ける。ワーカーに渡すのは、読むだけの view。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 19-dispatch 2
examples/borrow/try.sh reject 19-dispatch
```
