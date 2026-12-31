# ログの一部を読むのに、写しは要るか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/01-base)

**要らない。view は元の場所の値をそのまま読む。view が無くなれば、ログにまた書き足せる。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc closeGate() =
  var log = @[2, 6, 3, 4]
  var copy: seq[int] = @[]
  for i in 2 .. 3: copy.add log[i]
  log.add 5
  var total = 0
  for n in shifts(copy): total += n
  echo "gate B ", total
  echo "next ", log[4]
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
gate B 7
next 5
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc closeGate() =
  var log = @[2, 6, 3, 4]
  var total = 0
  block:
    let gates: array[Gate, openArray[int]] = [
      log.toOpenArray(0, 1), log.toOpenArray(2, 3)]
    for n in shifts(gates[gateB]):
      when defined(borrowConflict):
        log.add 5  # rejected
      total += n
  log.add 5
  echo "gate B ", total
  echo "next ", log[4]
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/01-base/step2.nim(25, 9) Error: 'log' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

`log.add` は、値を広い場所へ移すことがある。そのとき使用中の view が残っていると、古い場所を指したままになる。だから view ができてから、それを囲むブロックが終わるまで、`log` は変更できない。

## どこまでできるか

- 貸し出しはブロックの終わりまで続き、最後に読んだ所では終わらない。早く終わらせるのは 04 で加わる機能。
- `borrow/base` の修正だけで動く。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `block` が無かったら、`log.add 5` はどこに置けるか。
<details><summary>答え</summary>この手続きの中には置けない。view が手続きの終わりまで生きるから。</details>

2. `shifts` は入口 B の二件を写すか。
<details><summary>答え</summary>写さない。受け取るのは view、つまり場所と長さだけ。</details>

3. ループの中で `log[0]` を読むのも断られるか。
<details><summary>答え</summary>断られない。止められるのは変更だけで、読むだけなら何人でも同時に読める。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 01-base 2
examples/borrow/try.sh reject 01-base
```
