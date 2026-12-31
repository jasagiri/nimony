# Can another thread read your list without a copy?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/13-tasks)

**Yes. As long as the handle of the task exists, the list cannot change, also while the task is paused.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc report() =
  var readings = @[23, 30, 32, 27, 31, 29]
  var snapshot: seq[int] = @[]
  for reading in readings:
    snapshot.add reading

  readings.add 34
  echo "urgent ", countHot([26, 35], 0)
  echo "daily ", countHot(snapshot, 0)
  echo "stored ", readings.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
urgent 1
daily 3
stored 7
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc report() {.raises.} =
  let pool = newBorrowPool(1)
  var readings = @[23, 30, 32, 27, 31, 29]
  block:
    var daily = submitBorrowed(readings.toOpenArray(), pool, 0, countHot, 2)
    let checkpoint = daily.waitBorrowed()
    doAssert checkpoint.phase == taskPaused and checkpoint.processed == 2
    when defined(borrowConflict):
      readings.add 34  # rejected
    var urgent = submitOwned(@[26, 35], pool, 0, countHot, 2)
    echo "urgent ", urgent.finishBorrowed().value
    echo "daily ", daily.finishBorrowed().value

  readings.add 34
  echo "stored ", readings.len
  pool.shutdown()
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/13-tasks/step2.nim(25, 7) Error: 'readings' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

The handle keeps the view, so the ordinary rule for views is enough: no change while it lives. When the handle goes away it waits until no worker can touch the list. So the list is safe on every way out of the block, also when an error is raised.

## Where it ends

- The worker gets a proc without side effects, and the accumulator is a plain value.
- A paused task takes no worker. One that never returns still holds everyone up.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Is the list free after `finishBorrowed`?
<details><summary>Answer</summary>No, only when the handle <code>daily</code> is gone, at the end of the block.</details>

2. Why does `urgent` finish first although there is one worker?
<details><summary>Answer</summary><code>daily</code> paused after two readings and gave the worker back.</details>

3. Why does `urgent` not lend anything?
<details><summary>Answer</summary>It was given its list for good, with <code>submitOwned</code>.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 13-tasks 2
examples/borrow/try.sh reject 13-tasks
```
