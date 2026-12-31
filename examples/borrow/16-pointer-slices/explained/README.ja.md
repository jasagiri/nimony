# ポインター越しの配列でも、二か所を同時に変更できるか

> 想定読者: Nim を読めて、`openArray` を知っている人。Nimony の借用の説明は読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 検査の内部のしくみ。目安: 3 分。

[English](README.md) · [ソース](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/16-pointer-slices)

**できる。二つの区間が離れていればよい。途中でポインターを移してもかまわない。**

## 一枚で

![2 段目の行を上から下へ並べ、その横に、貸し出し中の間を示す帯を配列ごとに置いた図](figures/loan.ja.svg)

帯は持ち主ごとに一本。青は読み取りの貸し出し中で、誰も変更できない。橙は書き込みの貸し出し中で、借りた側だけが使える。白は空き。× はコンパイラーが断る変更、✓ は通る変更。

## 順に見る

### 1. 写しで作業する

1 段目は二つの写しで作業し、両方を書き戻す。

<!-- source: ../step1.nim -->
```nim
proc renumber() =
  var plan = @[1, 2, 1, 2]
  var waiting = @[99]
  var front = [plan[0], plan[1]]
  var back = [plan[2], plan[3]]
  for i in 0 .. 1:
    front[i] += 10
    back[i] += 20
    plan[i] = front[i]
    plan[i + 2] = back[i]
  echo "front ", plan[0], " ", plan[1]
  echo "back ", plan[2], " ", plan[3]
  echo "waiting ", waiting[0]
```

どちらの段も、表示は同じ:

<!-- source: recorded.txt -->
```
front 11 12
back 21 22
waiting 99
```

### 2. 写さずに借りる

2 段目では、こうなる:

<!-- source: ../step2.nim -->
```nim
proc renumber() =
  var plan = @[1, 2, 1, 2]
  var waiting = @[99]
  var desk = addr plan
  let coach = desk
  let front = desk[].toMutOpenArray(0, 1)
  desk = addr waiting
  when defined(borrowConflict):
    let back = coach[].toMutOpenArray(1, 3)  # rejected
  else:
    let back = coach[].toMutOpenArray(2, 3)
  for i in 0 .. 1:
    front[i] += 10
    back[i] += 20
  echo "front ", plan[0], " ", plan[1]
  echo "back ", plan[2], " ", plan[3]
  echo "waiting ", desk[][0]
```

### 3. 早すぎる変更

`-d:borrowConflict` を付けると、印のある行もコンパイルされ、そこで止まる:

<!-- source: recorded.txt -->
```
examples/borrow/16-pointer-slices/step2.nim(21, 16) Error: 'plan' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## なぜ安全か

二つの区間を比べる前に、同じ配列のものかを確かめる。`coach` は、移る前の `desk` を写したものなので、どちらの区間も `plan` の一部だと分かる。そのうえで、0〜1 と 2〜3 を 09 と同じように比べる。

## どこまでできるか

- 境界は、コンパイル中に証明できるものに限る。
- `{.feature: "lastViewRead".}` が要る。

二桁の番号は、[一覧](../../README.ja.md)にあるほかの例を指す。

## 理解度チェック

1. `waiting` が貸し出し中にならないのはなぜか。
<details><summary>答え</summary>view を作っていないから。<code>desk</code> が指しているだけ。</details>

2. 移した後の `desk[].toMutOpenArray(0, 0)` は通るか。
<details><summary>答え</summary>通る。それは別の配列、<code>waiting</code> の区間。</details>

3. 変更はどこに残るか。
<details><summary>答え</summary><code>plan</code> そのものに残る。書き戻しは要らない。</details>

## 動かしてみる

Nim・C コンパイラ・git・curl を使う:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 16-pointer-slices 2
examples/borrow/try.sh reject 16-pointer-slices
```
