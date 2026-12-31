# 写さずに借りる

[English](README.md)

例は、二段の小さいプログラム。`step1.nim` は借用を使わず、多くは写しを作る。`step2.nim` は写さずに借りて、同じ表示をする。`# rejected` の印のある行が一つあり、`-d:borrowConflict` を付けるとコンパイラーが断る。`explained/` には、どこからどこまで貸し出し中かを図にした説明が 1 ページずつある。

フォークでの試みで、本家の Nimony にはまだ無い機能。

## 始める

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 01-base 2
examples/borrow/try.sh reject 01-base
examples/borrow/try.sh check
```

`run` は 2 段目の表示を、`reject` は印のある行へのコンパイラーの答えを出す。`check` はすべての例を確かめる。

## 例の一覧

右の列は、その機能を持つ最小のブランチ `borrow/<名>`。14〜18 は `borrow-build/<名>`。`borrow-examples` にはすべて入っている。

まず、貸し出しとは何か、どう移るか:

| 例 | 見せること | ブランチ |
|---|---|---|
| [01-base](01-base/explained/README.ja.md) | 配列の二か所を、元の場所のまま読む | `base` |
| [02-views](02-views/explained/README.ja.md) | オブジェクトが view を持ち、手続きから返す | `views` |
| [03-core](03-core/explained/README.ja.md) | 選んだものだけが貸し出し中になる | `core` |
| [23-closure](23-closure/explained/README.ja.md) | コールバックが view を捕まえる | `views` |
| [24-parked](24-parked/explained/README.ja.md) | view が、待っている呼び出しと一緒に残る | `views` |

次に、貸し出しを短く、細かくするもの:

| 例 | 見せること | ブランチ |
|---|---|---|
| [04-last-read](04-last-read/explained/README.ja.md) | 最後に読んだ所で終わる | `last-read` |
| [05-sources](05-sources/explained/README.ja.md) | 戻り値が、読む引数を名前で示す | `sources` |
| [06-scalar](06-scalar/explained/README.ja.md) | 無いかもしれない要素一つの view | `scalar` |
| [07-fields](07-fields/explained/README.ja.md) | よその変数を読んだり変えたりするフィールド | `fields` |
| [12-forwarding](12-forwarding/explained/README.ja.md) | 同じ呼び出しで、ある要素に書き、別の要素を読む | `forwarding` |

一つの配列を分けて使う:

| 例 | 見せること | ブランチ |
|---|---|---|
| [08-regions](08-regions/explained/README.ja.md) | 動かしながら境界を確かめる二つの区間 | `regions` |
| [21-split](21-split/explained/README.ja.md) | 分割し、後で全体を返してもらう | `regions` |
| [09-slices](09-slices/explained/README.ja.md) | コンパイル中に境界を証明する二つの区間 | `slices` |
| [20-windows](20-windows/explained/README.ja.md) | 配列の部分に名前を付ける | `tables` |

入れ物・オブジェクト・スレッド:

| 例 | 見せること | ブランチ |
|---|---|---|
| [10-tables](10-tables/explained/README.ja.md) | view の表と、一件ずつの返却 | `tables` |
| [11-heap](11-heap/explained/README.ja.md) | view を持つ一つのオブジェクトに、名前が二つ | `heap` |
| [13-tasks](13-tasks/explained/README.ja.md) | ワーカーが配列を読み、休止する | `tasks` |
| [22-cancel](22-cancel/explained/README.ja.md) | 取り消したタスクが、まだ持っているもの | `tasks` |

ポインター越しに、そして組み合わせて:

| 例 | 見せること | ブランチ |
|---|---|---|
| [14-pointers](14-pointers/explained/README.ja.md) | ポインターが移っても view は残る | `pointers` |
| [15-pointer-last-read](15-pointer-last-read/explained/README.ja.md) | ポインター越しの 04 | `with-pointers/last-read` |
| [16-pointer-slices](16-pointer-slices/explained/README.ja.md) | ポインター越しの 09 | `with-pointers/slices` |
| [17-pointer-fields](17-pointer-fields/explained/README.ja.md) | ポインター越しの 07 | `with-pointers/fields` |
| [18-pointer-tasks](18-pointer-tasks/explained/README.ja.md) | ポインター越しの 13 | `with-pointers/tasks` |
| [19-dispatch](19-dispatch/explained/README.ja.md) | ワーカーが片方を読む間に、もう片方を変える | `all` |
