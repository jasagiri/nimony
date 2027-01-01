# How does a loop that never returns get new code?

> Written for: someone who can read Nim and has seen the video, or only its title, but has not read the code of the live reload (assumed, not asked). Left out: how a reload works inside, which is in `doc/live_reload.md` of the pull request. Time: 3 minutes.

[日本語](README.ja.md) · [Video 03](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8098186573) · [Source](https://github.com/jasagiri/nimony/tree/live-examples/examples/live/03-voices)

**It calls a proc in each round. The loop stays as it is, and the next call reaches the new version.**

## On one page

![The steps from top to bottom, beside two lanes that never break: the code in use and the data](figures/story.en.svg)

The left lane is the code: the number is the step whose code new calls reach. The right lane is the data. Both belong to one process, which runs from top to bottom.

| What changes | What stays | Why it can stay |
|---|---|---|
| `choir`, then `altoVerse`, then `bassVerse`, one at a time | Both threads, and the globals they write to | The loops have not changed. Each of them calls a proc in every round, and a call reaches the newest version |

## Step by step

### 1. One thread sings

A thread sings alto, in a loop that never returns.

### 2. Add a second voice

Add a second voice.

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

A new thread joins. The old one goes on.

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

### 3. Change only the alto

Change only what the alto sings.

<!-- output: diff3 -->
```diff
< proc altoVerse() = atomicStore(alto, 1)
> proc altoVerse() = atomicStore(alto, 2)
```

Its loop goes on and calls the new version.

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

### 4. Change only the bass

Now only the bass.

<!-- output: diff4 -->
```diff
< proc bassVerse() = atomicStore(bass, 1)
> proc bassVerse() = atomicStore(bass, 2)
```

Each voice changes on its own.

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

## Why it goes on

A call that is in progress finishes in its old code, and a loop that never returns is such a call. So the loops only call a proc and sleep, and what may change is in the proc. The code is replaced while the first thread is in `maybeHotCodeReload`; the singers do not have to call it.

## Where it ends

- A change in the loop itself, as in `singAlto`, has no effect on the thread that runs. The answer is `NOT in effect yet`, and a thread that is started later runs the new loop.
- `step5.nim` in the directory above goes one step further.
- The outputs are from a run on macOS arm64. Its pauses are longer than in the published source, so that one can follow. The time at `$` is when the answer came, not when the command was given. Times and counts differ from run to run.
- The video shows an earlier version, which could also replace code in the middle of a loop. Its programs did not call `maybeHotCodeReload`.

Numbers such as 05 or 16 are other examples: [01 to 14](https://github.com/jasagiri/nimony/tree/live-examples/examples/live), [15 to 22](https://github.com/nim-lang/nimony/pull/3651#issuecomment-8109041263).

## Check yourself

1. `choir` calls `join 1, singAlto` in every round. Why does the reload not start a second alto?
<details><summary>Answer</summary><code>join</code> starts a thread only while <code>singers</code> is too small, and <code>singers</code> is a global that keeps its value.</details>

2. Step 3 changes `altoVerse`. What does the thread of the bass notice?
<details><summary>Answer</summary>Nothing but the short stop. Its code is the same in the new version.</details>

3. You change the loop of `singAlto` itself. What does the running thread do?
<details><summary>Answer</summary>It goes on in its old loop, and <code>reload</code> says <code>NOT in effect yet</code>.</details>

## Run it

Linux x86-64 or macOS arm64, with Nim, a C compiler, git and curl:

```
git clone -b live-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
bin/hastur build nifexec
examples/live/try.sh run 03-voices
```

In a second terminal, in the same directory:

```
examples/live/try.sh step 03-voices 2
examples/live/try.sh step 03-voices 3
examples/live/try.sh step 03-voices 4
```
