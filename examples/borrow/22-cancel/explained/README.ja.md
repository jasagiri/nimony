# 検索を取り消した。もうアルバムを変更してよいか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/22-cancel)

**まだよくない。検索は止まるが、タスクの取っ手が無くなるまで、アルバムは貸し出し中のまま。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc search() {.raises.} =
  let pool = newBorrowPool(1)
  var album = @[80, 20, 90, 60, 10, 70]
  var copy: seq[int] = @[]
  for focus in album: copy.add focus
  var job = submitOwned(move(copy), pool, 0, sharp, 2)
  discard job.waitBorrowed()
  doAssert job.cancelBorrowed()
  album.add 55
  let found = job.finishBorrowed()
  echo "looked at ", found.processed, ", sharp ", found.value
  echo "album ", album.len
  pool.shutdown()
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
looked at 2, sharp 1
album 7
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc search() {.raises.} =
  let pool = newBorrowPool(1)
  var album = @[80, 20, 90, 60, 10, 70]
  block:
    var job = submitBorrowed(album.toOpenArray(), pool, 0, sharp, 2)
    discard job.waitBorrowed()
    doAssert job.cancelBorrowed()
    when defined(borrowConflict):
      album.add 55  # rejected
    let found = job.finishBorrowed()
    echo "looked at ", found.processed, ", sharp ", found.value
  album.add 55
  echo "album ", album.len
  pool.shutdown()
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/22-cancel/step2.nim(23, 7) Error: 'album' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

`cancelBorrowed` が間に合ったかどうかは、動かすまで分からない。ワーカーが、まだ一区切りを処理している途中かもしれない。取っ手の終わりはソースの上で決まった場所で、そこではワーカーが読み終えるまで待つ。検査が頼れるのは、この場所のほう。

## どこまでできるか

- 取り消しが効くのは区切りの間。長い区切りは、最後まで処理してから止まる。
- タスクがもう終わっていれば、`cancelBorrowed` は `false` を返す。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `looked at 2` は何を表すか。
<details><summary>答え</summary>取り消す前に読んだ写真の数。</details>

2. 取り消すと、結果は捨てられるか。
<details><summary>答え</summary>捨てられない。<code>finishBorrowed</code> が、最後の区切りの値を返す。</details>

3. 取り消した直後にアルバムを変更できるようにするには、どうするか。
<details><summary>答え</summary>そこでブロックを終わらせ、取っ手を無くす。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 22-cancel 2
examples/borrow/try.sh reject 22-cancel
```
