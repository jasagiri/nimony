# オブジェクトに、写しの代わりに view を持たせられるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/02-views)

**持たせられる。view がオブジェクトに入り、作った手続きから返り、別の値に置き換わるところまで、コンパイラーが追う。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc receive() =
  var previous = @[6, 10]
  var buffer = @[7, 12, 14, 16]
  var screen = Display(current: decode(previous))
  screen.current = decode(buffer)
  previous.add 9
  buffer.add 8
  report(screen.current)
  echo "buffer length ", buffer.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
channel 7 total 42
buffer length 5
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc receive() =
  var previous = @[6, 10]
  var buffer = @[7, 12, 14, 16]
  block:
    var screen = Display(current: decode(previous))
    screen.current = decode(buffer)
    previous.add 9
    when defined(borrowConflict):
      buffer.add 8  # rejected
    report(screen.current)
  buffer.add 8
  echo "buffer length ", buffer.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/02-views/step2.nim(36, 7) Error: 'buffer' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

`decode` が返す `Packet` には view が入っている。その view が引数の中を指すことを検査は知っているので、貸し出しも一緒に移り、二段のオブジェクトの奥の `screen` まで届く。パケットが置き換わると、`previous` はすぐに空く。

## どこまでできるか

- オブジェクトはバッファより長く生きられない。`receive` から `screen` を返すと断られる。
- 戻り値がどの引数を読むかは、ここでは決まった規則による。名前で指定できるのは 05 から。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. ブロックの中なのに、`previous.add 9` が通るのはなぜか。
<details><summary>答え</summary>表示を <code>buffer</code> に切り替えたので、<code>previous</code> を指す view が残っていないから。</details>

2. 切り替えのときに写されるのは何か。
<details><summary>答え</summary>チャンネル番号と、場所と長さ。測定値は一つも写さない。</details>

3. 別の手続きを通して `buffer.add 8` を呼べば通るか。
<details><summary>答え</summary>通らない。<code>buffer</code> を <code>var</code> で渡すことも変更とみなされる。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 02-views 2
examples/borrow/try.sh reject 02-views
```
