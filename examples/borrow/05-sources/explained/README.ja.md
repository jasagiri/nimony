# 戻り値がどの引数を読むかを、どう書くか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/05-sources)

**シグネチャに `from (jazz, rock)` と書く。名前を挙げなかった引数は空いたままになる。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc queueTracks() =
  var requests = @[1]
  var jazz = @[41, 42]
  var rock = @[31, 32, 33]
  let queue = playlist(requests, jazz, rock)
  requests.add 0
  echo "playlist ", queue[0], " ", queue[1]
  echo "requests ", requests.len
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
playlist 41 42
requests 2
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc queueTracks() =
  var requests = @[1]
  var jazz = @[41, 42]
  var rock = @[31, 32, 33]
  let pick: Picker = playlist
  let queue = pick(requests.toOpenArray(), jazz.toOpenArray(), rock.toOpenArray())
  requests.add 0
  when defined(borrowConflict):
    jazz.add 43  # rejected
  echo "playlist ", queue[0], " ", queue[1]
  echo "requests ", requests.len
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/05-sources/step2.nim(27, 5) Error: 'jazz' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

呼ぶ側から見えるのはシグネチャだけなので、約束はそこに書く。手続きの中身はその約束と照らし合わせるので、`playlist` から `requests` の view を返すと断られる。手続きの型も約束を持つから、変数を通した呼び出しでも守られる。

## どこまでできるか

- どちらが選ばれたかは呼ぶ側には分からないので、`jazz` と `rock` の両方が貸し出し中になる。
- 戻り値が `var T` のときは、指定できる引数は一つだけ。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `from (jazz)` と書いて `rock` を返すとどうなるか。
<details><summary>答え</summary>中身が約束を守らないので、コンパイラーが断る。</details>

2. `from` の無い手続きを `Picker` に入れられるか。
<details><summary>答え</summary>入れられない。約束が違うから。</details>

3. プログラムが動くとき、この一覧は残っているか。
<details><summary>答え</summary>残っていない。検査のためだけにある。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 05-sources 2
examples/borrow/try.sh reject 05-sources
```
