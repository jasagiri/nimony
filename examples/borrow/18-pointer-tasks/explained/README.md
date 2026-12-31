# A thread reads what a pointer led to. May the pointer move on?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/18-pointer-tasks)

**Yes. The recorder can start the next list, and the one being read stays locked.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc record() {.raises.} =
  let pool = newBorrowPool(1)
  var clip = @[9, 0, 8, 1]
  var next: seq[int] = @[]
  var copy: seq[int] = @[]
  for level in clip: copy.add level
  block:
    var job = submitOwned(move(copy), pool, 0, quiet, 2)
    next.add 7
    echo "quiet frames ", job.finishBorrowed().value
  echo "next frames ", next.len
  pool.shutdown()
```

Both steps print the same:

<!-- source: recorded.txt -->
```
quiet frames 2
next frames 1
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc record() {.raises.} =
  let pool = newBorrowPool(1)
  var clip = @[9, 0, 8, 1]
  var next: seq[int] = @[]
  var recorder = addr clip
  let original = recorder
  block:
    var job = submitBorrowed(recorder[].toOpenArray(), pool, 0, quiet, 2)
    doAssert job.waitBorrowed().phase == taskPaused
    recorder = addr next
    recorder[].add 7
    when defined(borrowConflict):
      original[].add 7  # rejected
    echo "quiet frames ", job.finishBorrowed().value
  original[].setLen 0
  echo "next frames ", next.len
  pool.shutdown()
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/18-pointer-tasks/step2.nim(29, 7) Error: 'clip' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

This is 13 and 14 together. The loan was made for `clip` when the job was submitted, and the handle of the job keeps it. Where `recorder` leads later does not matter.

## Where it ends

- The limits of 13 and 14 both apply.
- One thread hands out and collects the jobs. The handles are not for sharing.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Why is `original` needed?
<details><summary>Answer</summary>To get back to <code>clip</code> after <code>recorder</code> has moved.</details>

2. When may `clip` be emptied?
<details><summary>Answer</summary>After the block, when the handle has gone and no worker reads.</details>

3. Would it be enough to call `cancelBorrowed`?
<details><summary>Answer</summary>No. See 22: the loan lasts as long as the handle.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 18-pointer-tasks 2
examples/borrow/try.sh reject 18-pointer-tasks
```
