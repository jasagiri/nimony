# ある要素に書きながら、別の要素を読む手続きを呼べるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/12-forwarding)

**二つが違う要素だとコンパイラーに分かれば呼べる。`fields[0]` と `fields[1]` なら分かる。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 先に写す

1 段目は、借用を使わずに動く。代わりに写しが要る。

<!-- source: ../step1.nim -->
```nim
proc ship() =
  var fields = @["draft", "Mina"]
  let savedName = fields[1]
  writeLabel(fields[0], savedName)
  echo fields[0]
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
To Mina
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc ship() =
  var fields = @["draft", "Mina"]
  when defined(borrowConflict):
    writeLabel(label(fields), fields[0])  # rejected
  else:
    writeLabel(fields[0], fields[1])
  echo fields[0]
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/12-forwarding/step2.nim(22, 16) Error: mutable argument aliases with immutable parameter [pass --verbose for the Final IR]
```

## なぜ安全か

`writeLabel` は、名前を読む前に出力欄を空にする。二つが同じ文字列なら、名前が消えてしまう。そこで呼び出しの引数どうしを比べ、書く場所が読む場所と同じでないことを確かめる。`label` の戻り値が `fields` の中を指すことは、シグネチャから分かる。

## どこまでできるか

- 添字が両方とも変数なら、違うと証明できないかぎり、同じ要素とみなす。
- 分からないときは、1 段目のように先に名前を写す。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `writeLabel(fields[1], fields[1])` は通るか。
<details><summary>答え</summary>通らない。同じ要素に書いて、同じ要素を読む。</details>

2. 2 段目で、名前は何回写されるか。
<details><summary>答え</summary>一回だけ。宛名に入れるために写す。</details>

3. 断られる行が動いたら、何が起きるか。
<details><summary>答え</summary>読む前に、元の文字列が "To " で上書きされる。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 12-forwarding 2
examples/borrow/try.sh reject 12-forwarding
```
