# If one field is lent through a pointer, can the others change?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/17-pointer-fields)

**Yes. Only `lap` is lent, so `runner` can change.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc announce() =
  var watch = Watch(lap: 42, runner: 7)
  let card = Card(time: watch.lap)
  inc watch.runner
  echo "lap ", card.time
  echo "runner ", watch.runner
  watch.lap = 43
  echo "next lap ", watch.lap
```

Both steps print the same:

<!-- source: recorded.txt -->
```
lap 42
runner 8
next lap 43
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc announce() =
  var watch = Watch(lap: 42, runner: 7)
  block:
    let timer = addr watch
    let display = timer
    let card = Card(time: display.lap)
    inc watch.runner
    when defined(borrowConflict):
      watch.lap = 0  # rejected
    echo "lap ", card.time
    echo "runner ", watch.runner
  watch.lap = 43
  echo "next lap ", watch.lap
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/17-pointer-fields/step2.nim(27, 12) Error: 'watch' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

The loan names the whole way to the value: from `display` to `timer` to `watch`, and there to `lap`. `runner` is another place, whether it is reached by the variable or by a pointer.

## Where it ends

- It needs `{.feature: "borrowedFields".}`.
- The pointer that you lend through must be a `let`. If it could be moved, the compiler refuses the field.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Would `timer.lap = 0` be accepted instead?
<details><summary>Answer</summary>No. It is the same place, only by another way.</details>

2. Would `timer.runner = 9` be?
<details><summary>Answer</summary>Yes, for the same reason that <code>inc watch.runner</code> is.</details>

3. What did step 1 copy?
<details><summary>Answer</summary>One number. Borrowing pays off for larger fields; here it shows the rule.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 17-pointer-fields 2
examples/borrow/try.sh reject 17-pointer-fields
```
