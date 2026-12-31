# Can you write as soon as you have read the last value?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/04-last-read)

**Yes, with `lastViewRead`. The loan ends at the last read, not at the end of the block.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc finish() =
  var times = @[5, 7, 6]
  var average = 0
  block:
    let laps = times.toOpenArray()
    average = (laps[0] + laps[1] + laps[2]) div laps.len
  times.add average
  echo "pace ", times[3]
  echo "entries ", times.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
pace 6
entries 4
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc finish() =
  var times = @[5, 7, 6]
  let laps = times.toOpenArray()
  when defined(borrowConflict):
    times.add 0  # rejected
  let first = laps[0]
  let second = laps[1]
  let third = laps[2]
  let average = (first + second + third) div laps.len
  times.add average
  echo "pace ", times[3]
  echo "entries ", times.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/04-last-read/step2.nim(17, 5) Error: 'times' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

The checker looks at what can still run after a line. After `third` no path leads to another read of an element of `laps`, so nobody would notice if `times` moved. `laps.len` is part of the view itself and does not touch the times.

## Where it ends

- It must be turned on with `{.feature: "lastViewRead".}`.
- It is for local views of plain values. A view that was stored elsewhere or passed on keeps its loan.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What happens if you print `laps[0]` after `times.add average`?
<details><summary>Answer</summary><code>times.add</code> is refused, as a read follows it.</details>

2. And in a loop that reads `laps` in every round?
<details><summary>Answer</summary>Then the last read of one round is followed by those of the next, so the loan lasts for the whole loop.</details>

3. Does the program run faster?
<details><summary>Answer</summary>No. Only the check changes, the code is the same.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 04-last-read 2
examples/borrow/try.sh reject 04-last-read
```
