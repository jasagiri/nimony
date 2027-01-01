# 終わらないループは、どうやって新しいコードに移るか

> 想定読者: Nim を読めて、動画か題名だけを見た人。live reload のコードは読んでいない (聞いて確かめたのではなく、そう想定した)。省いたもの: 差し替えの内部のしくみ (PR の `doc/live_reload.md` にある)。目安: 3 分。

[English](README.md) · [動画 03](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8098186573) · [ソース](https://github.com/jasagiri/nimony/tree/live-examples/examples/live/03-voices)

**周ごとに手続きを呼べばよい。ループはそのままで、次の呼び出しが新しい版に届く。**

## 一枚で

![上から下へ順に並べた手順と、途切れない 2 本の帯 (使っているコードと、データ)](figures/story.ja.svg)

左の帯はコードで、数字は「これから呼ぶと、どの段のコードに届くか」。右の帯はデータ。どちらも、上から下まで動き続ける 1 つのプロセスのもの。

| 変わるもの | 残るもの | なぜ残せるか |
|---|---|---|
| `choir`、`altoVerse`、`bassVerse` を 1 つずつ | 2 本のスレッドと、書き込み先の大域変数 | ループは変わっていない。どのループも周ごとに手続きを呼び、その呼び出しは最新の版に届く |

## 順に見る

### 1. 1 本のスレッドが歌う

スレッドがアルトを歌う。ループは終わらない。

### 2. 2 つめの声を足す

2 つめの声を足す。

<!-- output: diff2 -->
```diff
> proc bassVerse() = atomicStore(bass, 1)
> proc singBass(p: pointer) {.nimcall.} =
>   while true:
>     bassVerse()
>     sleep 1
...
>   join 2, singBass
```

新しいスレッドが加わり、前のスレッドも続いている。

<!-- source: recorded.txt -->
```
  7.67 | alto sings verse 1, bass verse 0
  8.02   the changed source is saved
  8.08 | alto sings verse 1, bass verse 0
  8.49 | alto sings verse 1, bass verse 0
  8.49 $ nifexec reload nimcache/n/voi6xh7ss1/voi6xh7ss1.asm.nif
         applied in 458.6 ms (build 188.2 ms, link 36.3 ms, program stopped 1.6 ms)
         changed: choir.0.voi6xh7ss1
         exit code 0
  8.89 | alto sings verse 1, bass verse 1
  9.30 | alto sings verse 1, bass verse 1
```

### 3. アルトだけを変える

アルトが歌うものだけを変える。

<!-- output: diff3 -->
```diff
< proc altoVerse() = atomicStore(alto, 1)
> proc altoVerse() = atomicStore(alto, 2)
```

ループはそのまま続き、新しい版を呼ぶ。

<!-- source: recorded.txt -->
```
 15.37 | alto sings verse 1, bass verse 1
 15.50   the changed source is saved
 15.78 | alto sings verse 2, bass verse 1
 15.78 $ nifexec reload nimcache/n/voi6xh7ss1/voi6xh7ss1.asm.nif
         applied in 272.2 ms (build 107.7 ms, link 33.6 ms, program stopped 0.7 ms)
         changed: altoVerse.0.voi6xh7ss1
         exit code 0
 16.18 | alto sings verse 2, bass verse 1
 16.59 | alto sings verse 2, bass verse 1
```

### 4. バスだけを変える

次はバスだけ。

<!-- output: diff4 -->
```diff
< proc bassVerse() = atomicStore(bass, 1)
> proc bassVerse() = atomicStore(bass, 2)
```

声ごとに、別々に変えられる。

<!-- source: recorded.txt -->
```
 22.66 | alto sings verse 2, bass verse 1
 22.78   the changed source is saved
 23.06 | alto sings verse 2, bass verse 1
 23.07 $ nifexec reload nimcache/n/voi6xh7ss1/voi6xh7ss1.asm.nif
         applied in 276.8 ms (build 121.9 ms, link 32.1 ms, program stopped 0.6 ms)
         changed: bassVerse.0.voi6xh7ss1
         exit code 0
 23.47 | alto sings verse 2, bass verse 2
 23.88 | alto sings verse 2, bass verse 2
```

## なぜ続けられるか

実行中の呼び出しは、古いコードのまま最後まで進む。終わらないループも、そういう呼び出しの 1 つ。そこでループは手続きを呼んで眠るだけにし、変わりうるものは手続きに入れる。コードが替わるのは、最初のスレッドが `maybeHotCodeReload` の中にいる間。歌うスレッドがそれを呼ぶ必要は無い。

## どこまでできるか

- `singAlto` のループそのものを変えても、動いているスレッドには効かない。返事は `NOT in effect yet` になり、あとから始めたスレッドが新しいループで走る。
- 上のフォルダの `step5.nim` は、この続きの 1 手。
- 出力は macOS arm64 で動かしたもの。目で追えるように、公開しているソースより間隔を長くしてある。`$` の行の時刻は、打った時でなく、答えが出た時。時間や回数は、動かすたびに変わる。
- 動画は前の版で録ったもの。その版ではループの途中でもコードを替えられたので、プログラムは `maybeHotCodeReload` を呼んでいない。

05 や 16 のような番号は、ほかの例を指す: [01〜14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live)、[15〜22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263)。

## 理解度チェック

1. `choir` は毎周 `join 1, singAlto` を呼ぶ。差し替えのあとに、アルトが 2 本にならないのはなぜか。
<details><summary>答え</summary><code>join</code> は <code>singers</code> が足りないときだけスレッドを始める。<code>singers</code> は大域変数なので、値が残っている。</details>

2. step 3 は `altoVerse` を変える。バスのスレッドに変化はあるか。
<details><summary>答え</summary>短く止まるほかは無い。新しい版でも、コードは同じ。</details>

3. `singAlto` のループそのものを変えたら、動いているスレッドはどうなるか。
<details><summary>答え</summary>古いループのまま続き、<code>reload</code> は <code>NOT in effect yet</code> と答える。</details>

## 動かしてみる

Linux x86-64 か macOS arm64 で、Nim・C コンパイラ・git・curl を使う:

```
git clone -b live-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
bin/hastur build nifexec
examples/live/try.sh run 03-voices
```

2 つ目の端末で、同じフォルダから:

```
examples/live/try.sh step 03-voices 2
examples/live/try.sh step 03-voices 3
examples/live/try.sh step 03-voices 4
```
