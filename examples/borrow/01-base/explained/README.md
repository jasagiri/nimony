# Which part of the log do you need to copy before you read it?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/01-base)

**None. A view reads the counts in place, and the log can grow again when the views are gone.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc closeGate() =
  var log = @[2, 6, 3, 4]
  var copy: seq[int] = @[]
  for i in 2 .. 3: copy.add log[i]
  log.add 5
  var total = 0
  for n in shifts(copy): total += n
  echo "gate B ", total
  echo "next ", log[4]
```

Both steps print the same:

<!-- source: recorded.txt -->
```
gate B 7
next 5
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc closeGate() =
  var log = @[2, 6, 3, 4]
  var total = 0
  block:
    let gates: array[Gate, openArray[int]] = [
      log.toOpenArray(0, 1), log.toOpenArray(2, 3)]
    for n in shifts(gates[gateB]):
      when defined(borrowConflict):
        log.add 5  # rejected
      total += n
  log.add 5
  echo "gate B ", total
  echo "next ", log[4]
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/01-base/step2.nim(25, 9) Error: 'log' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

`log.add` may move the counts to a larger piece of memory. A view that is still in use would then point at the old piece. So nothing may change `log` from the moment a view of it exists until the block around the view ends.

## Where it ends

- The loan lasts until the end of the block, not until the last read. Ending it earlier is what 04 adds.
- This works with the fixes in `borrow/base` alone.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Where would you put `log.add 5` if there were no `block`?
<details><summary>Answer</summary>Nowhere in this proc: the views would live until its end.</details>

2. Does `shifts` copy the two counts of gate B?
<details><summary>Answer</summary>No. It gets the view, which is an address and a length.</details>

3. Is reading `log[0]` inside the loop refused, too?
<details><summary>Answer</summary>No. Only changes are; any number of readers can share it.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 01-base 2
examples/borrow/try.sh reject 01-base
```
