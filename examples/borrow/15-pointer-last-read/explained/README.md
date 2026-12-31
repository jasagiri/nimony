# Does the loan also end at the last read when a pointer is involved?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/15-pointer-last-read)

**Yes. Reader and writer lead to one list, and the writer may go on once the last value is read.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc scan() =
  var counts = @[2, 8, 3]
  let scanner = addr counts
  var total = 0
  block:
    let row = scanner[].toOpenArray()
    total = row[0] + row[1] + row[2]
  counts.add total
  echo "total ", counts[3]
  echo "lines ", counts.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
total 13
lines 4
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc scan() =
  var counts = @[2, 8, 3]
  let scanner = addr counts
  let writer = scanner
  let row = scanner[].toOpenArray()
  when defined(borrowConflict):
    writer[].add 0  # rejected
  let first = row[0]
  let second = row[1]
  let third = row[2]
  let total = first + second + third
  writer[].add total
  echo "total ", counts[3]
  echo "lines ", counts.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/15-pointer-last-read/step2.nim(19, 5) Error: 'counts' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

This is 04 and 14 together. The checker knows that `writer` and `scanner` lead to `counts`, and that no element of `row` is read after `third`.

## Where it ends

- Both parts have their own limits: see 04 for views that were passed on, and 14 for pointers from outside.
- It needs `{.feature: "lastViewRead".}`.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What changes if `writer` leads to another list?
<details><summary>Answer</summary>Then it could write at any time.</details>

2. What if `scanner` is used to read `counts` after the last line?
<details><summary>Answer</summary>That is fine. It looks at the list as it is then, not at the old view.</details>

3. Which line of step 1 is not needed any more?
<details><summary>Answer</summary>The <code>block</code> around the view.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 15-pointer-last-read 2
examples/borrow/try.sh reject 15-pointer-last-read
```
