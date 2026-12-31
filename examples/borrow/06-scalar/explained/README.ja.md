# 見たい要素が無いかもしれないとき、何を受け取るか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/06-scalar)

**`Borrowed[T]`。要素一つを指す view で、空のこともある。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc run() =
  var frames = @[Frame(number: 1, pixels: [5, 6, 7, 8]),
                 Frame(number: 2, pixels: [42, 43, 44, 45])]
  show(frames, 1)
  show(frames, 2)
  frames.add Frame(number: 3, pixels: [9, 10, 11, 12])
  echo "frames ", frames.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
frame 2, first pixel 42
missing index 2
frames 3
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc show(frames: var seq[Frame]; index: int) =
  let preview = Preview(frame: frames.borrowAt(index))
  if not preview.frame.hasValue:
    echo "missing index ", index
    return
  when defined(borrowConflict):
    frames.add Frame(number: 3, pixels: [9, 10, 11, 12])  # rejected
  echo "frame ", preview.frame.get.number, ", first pixel ", preview.frame.get.pixels[0]
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/06-scalar/step2.nim(23, 5) Error: 'frames' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

`borrowAt` は、要素が一つか、一つも無い view を作る。範囲の外の添字なら、エラーにならず空の view になる。view はフィールドにできるので、`Preview` はフレームを所有せずに持てる。

## どこまでできるか

- 読み取り専用。取っ手を通して要素を変更するには 07 を使う。
- 空のまま `get` を呼ぶとプログラムが止まる。先に `hasValue` を確かめる。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. 2 段目の `show` が `var seq[Frame]` を取るのはなぜか。
<details><summary>答え</summary>断られる行を置くためだけ。読むだけなら <code>var</code> は要らない。</details>

2. `index` が範囲の外のとき、一覧は貸し出し中か。
<details><summary>答え</summary>貸し出し中になる。コンパイラーは添字の値を知らないので、view があるとみなす。</details>

3. `run` が三枚目を足せるのはいつか。
<details><summary>答え</summary><code>show</code> から戻った後。プレビューはもう無い。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 06-scalar 2
examples/borrow/try.sh reject 06-scalar
```
