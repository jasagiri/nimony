# ポインターが別の配列に移ったら、前の配列の view はどうなるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/14-pointers)

**そのまま使えて、検査も続く。貸し出しは、ポインターでなく配列に付いている。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc checkout() =
  var first = @[30, 15]
  var next: seq[int] = @[]
  var active = addr first
  var receipt: seq[int] = @[]
  for price in active[]: receipt.add price
  active = addr next
  active[].add 12
  echo "invoice ", receipt[0] + receipt[1]
  echo "next order ", next[0]
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
invoice 45
next order 12
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc checkout() =
  var first = @[30, 15]
  var next: seq[int] = @[]
  var active = addr first
  let printer = active
  let receipt = printer[].toOpenArray()
  active = addr next
  active[].add 12
  when defined(borrowConflict):
    let adjustment = printer
    adjustment[].add 7  # rejected
  echo "invoice ", receipt[0] + receipt[1]
  echo "next order ", next[0]
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/14-pointers/step2.nim(22, 5) Error: 'first' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

検査は、それぞれのポインターが何を指しうるかを追う。`printer` と `adjustment` が指すのは、レシートが読んでいる `first`。`active` も前はそこを指していたが、移った。だから、`active` を通して `next` を変えても困らない。

## どこまでできるか

- 追えるのは、手元の変数から `addr` で作ったポインターだけ。外から来たものは追わない。
- `cast` を通すと、指す先が分からなくなる。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `active[].add 12` が `active = addr next` より前にあったらどうなるか。
<details><summary>答え</summary><code>first</code> を変えることになり、断られる。</details>

2. 最初の行の後も、レシートに `printer` は要るか。
<details><summary>答え</summary>要らない。view 自身が値段の場所を持っている。</details>

3. ポインターがあるだけで、貸し出し中になるか。
<details><summary>答え</summary>ならない。そこから作った view や、借りた場所だけが貸し出しになる。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 14-pointers 2
examples/borrow/try.sh reject 14-pointers
```
