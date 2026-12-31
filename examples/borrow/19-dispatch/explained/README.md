# Can a thread read one half while you change the other?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/19-dispatch)

**Yes. Split first, lend one part to the worker, and keep the other.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Check and copy

Step 1 checks the bounds by hand and gives the worker a copy.

<!-- source: ../step1.nim -->
```nim
proc dispatch(pool: BorrowPool; packedEnd, nextStart: int) {.raises.} =
  var queue = @[8, 5, 7, 4]
  if packedEnd < 0 or packedEnd > nextStart or nextStart >= queue.len:
    echo "check the split"
    return
  var packed: seq[int] = @[]
  for i in 0 ..< packedEnd: packed.add queue[i]
  var task = submitOwned(move(packed), pool, 0, sum, 1)
  queue[nextStart] += 2
  echo "packed ", task.finishBorrowed().value
  echo "next ", queue[nextStart]
```

Both steps print the same:

<!-- source: recorded.txt -->
```
packed 13
next 9
check the split
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc dispatch(pool: BorrowPool; packedEnd, nextStart: int) {.raises.} =
  var queue = @[8, 5, 7, 4]
  var group = queue.tryBorrowDisjoint([(0, packedEnd), (nextStart, queue.len)])
  if group.status != regionsReady or group.parts[1].len == 0:
    echo "check the split"
    return
  var task = submitBorrowed(group.parts[0].readView(), pool, 0, sum, 1)
  discard task.waitBorrowed()
  group.parts[1][0] = group.parts[1][0] + 2
  when defined(borrowConflict):
    group.parts[0][0] = group.parts[0][0] + 2  # rejected
  echo "packed ", task.finishBorrowed().value
  echo "next ", group.parts[1][0]
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/19-dispatch/step2.nim(27, 10) Error: 'group' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

The bounds were checked when the parts were made, see 08. From then on they are two owners. `readView` lends the first one for reading, the handle of the task keeps that loan, and the second is not concerned.

## Where it ends

- The status has to be checked before the parts are used: `dispatch(pool, 3, 2)` prints `check the split`.
- It combines `borrowregions` and `borrowtasks`, so it needs the `all` branch.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What is safe here without a lock?
<details><summary>Answer</summary>The thread and the program never touch the same element.</details>

2. Could two workers read the first part?
<details><summary>Answer</summary>Yes, if both get the same view: keep the result of <code>readView</code> in a <code>let</code> and submit it twice. A second call of <code>readView</code> is refused.</details>

3. Why is `readView` needed?
<details><summary>Answer</summary>A region may write. The worker gets a view that can only read.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 19-dispatch 2
examples/borrow/try.sh reject 19-dispatch
```
