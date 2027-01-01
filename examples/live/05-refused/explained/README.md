# What happens to the program when a reload goes wrong?

> Written for: someone who can read Nim and has seen the video, or only its title, but has not read the code of the live reload (assumed, not asked). Left out: how a reload works inside, which is in `doc/live_reload.md` of the pull request. Time: 3 minutes.

[日本語](README.ja.md) · [Video 05](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8098186573) · [Source](https://github.com/jasagiri/nimony/tree/live-examples/examples/live/05-refused)

**Nothing. A change is checked before anything is written, and the exit code says how it ended.**

## On one page

![The steps from top to bottom, beside two lanes that never break: the code in use and the data](figures/story.en.svg)

The left lane is the code: the number is the step whose code new calls reach. The right lane is the data. Both belong to one process, which runs from top to bottom.

| What changes | What stays | Why it can stay |
|---|---|---|
| Only `earn`, by the last of three edits | The purse with all its coins, also through the two edits that fail | 0: applied. 1: the build failed. 3: refused; here because there may be coins in the old layout, which the new code could not read |

## Step by step

### 1. A purse fills with coins

A purse fills with coins on the heap.

### 2. A typo

First a typo.

<!-- output: diff2 -->
```diff
<   result = purse.len
>   result = purse.length
...
<     echo "one: ", earn()
>     echo "two: ", earn()
```

It does not compile. The program runs on.

<!-- source: recorded.txt -->
```
  6.08 | one: 13
  6.51   the changed source is saved
  6.58 $ nifexec reload nimcache/n/ref8smyu/ref8smyu.asm.nif
         the build failed, the program runs on unchanged
         refused.nim(11, 17) Error: undeclared field: 'length' for type seq[ref Coin.Obj not nil]
         FAILURE: /private/tmp/claude-501/s/243663955114/scratchpad/rectree/bin/nifmake --base:. -j run --done:0,50 nimcache/ref8smyu.build.nif
         [left out here: 1 lines with the commands of the build]
         exit code 1
  6.58 | one: 14
  7.09 | one: 15
```

### 3. A field for coins on the heap

Then a new field for coins that are already on the heap.

<!-- output: diff3 -->
```diff
>   shiny: bool
...
<   result = purse.length
>   result = purse.len
...
<     echo "two: ", earn()
>     echo "one: ", earn()
```

Refused, with the reason. Nothing is broken, nothing is lost.

<!-- source: recorded.txt -->
```
 14.18 | one: 29
 14.60   the changed source is saved
 14.68 | one: 30
 14.81 $ nifexec reload nimcache/n/ref8smyu/ref8smyu.asm.nif
         refused: type `Coin.Obj.0.ref8smyu` changed: field `shiny.0` is new. There can be values of it on the heap, as the program has a `ref` to it
         exit code 3
 15.18 | one: 31
 15.69 | one: 32
```

### 4. A change that can be done

A change that can be done.

<!-- output: diff4 -->
```diff
<   shiny: bool
...
<   result = purse.len
>   result = 0
>   for c in purse: result += c.value
```

It applies, and the purse is still full.

<!-- source: recorded.txt -->
```
 23.82 | one: 48
 24.32   the changed source is saved
 24.33 | one: 49
 24.83 | one: 250
 24.84 $ nifexec reload nimcache/n/ref8smyu/ref8smyu.asm.nif
         applied in 506.7 ms (build 140.2 ms, link 30.8 ms, program stopped 1.2 ms)
         changed: earn.0.ref8smyu
         exit code 0
 25.33 | one: 255
 25.84 | one: 260
```

## Why it goes on

The new version is compiled first; that finds the typo. Then the types of the old and the new version are compared. `Coin` is a `ref object`, so there can be coins anywhere on the heap, still in the old layout. That is enough to refuse.

## Where it ends

- It is refused because such values can exist. Whether there are any at the moment is not looked at.
- The type can still change: under a new name with a conversion (14), or in the REPL (06).
- The outputs are from a run on macOS arm64. Its pauses are longer than in the published source, so that one can follow. The time at `$` is when the answer came, not when the command was given. Times and counts differ from run to run.
- The video shows an earlier version, which could also replace code in the middle of a loop. Its programs did not call `maybeHotCodeReload`.

Numbers such as 05 or 16 are other examples: [01 to 14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live), [15 to 22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263).

## Check yourself

1. A script reloads and gets exit code 3. Does it have to undo anything?
<details><summary>Answer</summary>No. The program is as it was. The edit is only in the source and in the files built from it.</details>

2. In 02 a type got a new field. Why not here?
<details><summary>Answer</summary>There all values were in globals. Here they are behind a <code>ref</code>, and nobody has a list of them.</details>

3. After the last edit the number is about five times as large. Did the coins change?
<details><summary>Answer</summary>No. <code>earn</code> now adds up their values, and a coin is worth 5.</details>

## Run it

Linux x86-64 or macOS arm64, with Nim, a C compiler, git and curl:

```
git clone -b live-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
bin/hastur build nifexec
examples/live/try.sh run 05-refused
```

In a second terminal, in the same directory:

```
examples/live/try.sh step 05-refused 2
examples/live/try.sh step 05-refused 3
examples/live/try.sh step 05-refused 4
```
