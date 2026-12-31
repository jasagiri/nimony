# A slice ends at `cursor`. What if `cursor` moves on?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/09-slices)

**The slice keeps the end it was made with. The checker knows that, and lets you borrow what comes after it.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc calibrate(lastOffset: int) =
  if lastOffset >= 0 and lastOffset < 5:
    var record = [1, 2, 11, 22, 13, 24]
    var offsets: seq[int] = @[]
    for i in 0 .. lastOffset: offsets.add record[i]
    let readings = record.toMutOpenArray(lastOffset + 1, 5)
    for i in 0 ..< readings.len:
      readings[i] = readings[i] - offsets[i mod offsets.len]
    stdout.write "corrected"
    for i in 0 ..< readings.len:
      stdout.write ' '
      stdout.write readings[i]
    stdout.write '\n'
```

Both steps print the same:

<!-- source: recorded.txt -->
```
corrected 10 20 12 22
corrected 1 10 21 12 23
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc calibrate(lastOffset: int) =
  if lastOffset >= 0 and lastOffset < 5:
    var record = [1, 2, 11, 22, 13, 24]
    var cursor = lastOffset
    let offsets = record.toOpenArray(0, cursor)
    when defined(borrowConflict):
      let readings = record.toMutOpenArray(cursor, 5)  # rejected
    else:
      inc cursor
      let readings = record.toMutOpenArray(cursor, 5)
    for i in 0 ..< readings.len:
      readings[i] = readings[i] - offsets[i mod offsets.len]
    stdout.write "corrected"
    for i in 0 ..< readings.len:
      stdout.write ' '
      stdout.write readings[i]
    stdout.write '\n'
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/09-slices/step2.nim(17, 22) Error: 'record' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

To accept two slices of one array, the checker must prove that the first ends before the second begins. It remembers the value `cursor` had when `offsets` was made. After `inc cursor` the new value is one more, so the slices cannot share an element.

## Where it ends

- The proof is made while compiling. If the numbers come from outside without a check, use 08.
- The example also turns on `lastViewRead`.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. The figure is for `calibrate(1)`. Where is the border for `calibrate(0)`?
<details><summary>Answer</summary>Between position 0 and 1: <code>offsets</code> has one element.</details>

2. What if `inc cursor` became `cursor += 2`?
<details><summary>Answer</summary>Still no shared element, but one reading would be left out.</details>

3. Why does the refused line start one element too early?
<details><summary>Answer</summary><code>cursor</code> is still the position of the last offset there.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 09-slices 2
examples/borrow/try.sh reject 09-slices
```
