# What does a callback lock when it captures a view?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/23-closure)

**The list behind the view, for as long as the callback exists.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc round() =
  var points = @[3, 1]
  var copy: seq[int] = @[]
  for p in points: copy.add p
  let score = proc(team: int): int {.closure.} = copy[team]
  points.add 2
  echo "home ", score(0), ", guests ", score(1)
  echo "entries ", points.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
home 3, guests 1
entries 3
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc round() =
  var points = @[3, 1]
  block:
    let view = points.toOpenArray()
    let score = proc(team: int): int {.closure.} = view[team]
    when defined(borrowConflict):
      points.add 2  # rejected
    echo "home ", score(0), ", guests ", score(1)
  points.add 2
  echo "entries ", points.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/23-closure/step2.nim(16, 7) Error: 'points' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

A closure is an object with what it captured as fields. So the rule is that of 02: who holds the closure holds the view. The list is lent until the block ends and the closure with it.

## Where it ends

- The callback stays where it was made: passing it to another proc or returning it is refused, as it could be kept there.
- A callback that should go further must own a copy, like in step 1.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What if the closure captured `points[0]` in a `let` before?
<details><summary>Answer</summary>That is a number of its own, so nothing is lent.</details>

2. Why does step 1 work without a block?
<details><summary>Answer</summary>The callback has its own list and does not care about <code>points</code>.</details>

3. Would the refused line do harm in every run?
<details><summary>Answer</summary>No. Only when the list has to move to grow, which is why such bugs are hard to find by testing.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 23-closure 2
examples/borrow/try.sh reject 23-closure
```
