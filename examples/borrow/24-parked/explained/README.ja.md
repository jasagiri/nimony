# 呼び出しが待っている間、読みかけの配列は貸し出し中か

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/24-parked)

**貸し出し中。view は、配列と同じフレームの中で、呼び出しと一緒に待つ。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc evening() =
  let order = Order()
  drive(delay serve(order, @[10, 20]))
  echo "kitchen"
  drive(order.resume)
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
serve 10
kitchen
serve 20
dishes 3
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc serve(order: Order; dishes: sink seq[int]) {.passive.} =
  var items = dishes
  block:
    let view = items.toOpenArray()
    echo "serve ", view[0]
    order.resume = delay()
    suspend()
    when defined(borrowConflict):
      items.add 30  # rejected
    echo "serve ", view[1]
  items.add 30
  echo "dishes ", items.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/24-parked/step2.nim(25, 7) Error: 'items' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

passive の手続きは、変数を、待っている間も残るフレームに置く。`items` も `view` もそこにある。検査から見ると、待つことは二つの読み取りの間にある一行にすぎない。配列は `sink` で渡されているので、外から変更されることも無い。

## どこまでできるか

- 呼ぶ側の配列の view を、遅らせた呼び出しには渡せない。再開したとき、呼ぶ側がもう無いかもしれない。
- ここではすべてが一つのスレッドで動く。スレッドを使うなら 13。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `kitchen` が二品の間に表示されるのはなぜか。
<details><summary>答え</summary><code>suspend</code> で <code>evening</code> に戻り、注文を再開するまで先へ進むから。</details>

2. 最初の行より前に `items.add 30` を置けるか。
<details><summary>答え</summary>置ける。まだ view が無い。</details>

3. 1 段目は、自由に変更できる代わりに何を払っているか。
<details><summary>答え</summary>待った後の一回の読み取りのために、全件を写している。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 24-parked 2
examples/borrow/try.sh reject 24-parked
```
